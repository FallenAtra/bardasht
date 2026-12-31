// مسابقه: کژوال (با ربات، بدون امتیاز رنک) و رنک (فقط آدم با آدم). گوشی هر حدود ۱ ثانیه همه‌ی حرکت‌هاش رو می‌فرسته؛ امتیاز
// رو سرور خودش از روی حرکت‌ها حساب می‌کنه.
import { botMoves, createMatch, levelOf, place, DURATION } from "./match.js";

const UNLOCK_SCORE = 2000; // آرنای ۳
const ALIVE = 4000; // صف‌نشینی که این‌قدر خبری ازش نیست حساب نمی‌شه
const COUNTDOWN = 4000;
const GIVE_UP = DURATION + 10000; // بعد از این منتظر حرکت‌های طرف مقابل نمی‌مونیم
const SLACK = 3000; // تأخیر شبکه
const MAX_MOVES = 200;

const between = (a, b) => a + Math.floor(Math.random() * (b - a + 1));

function replay(seed, moves, until = DURATION) {
  const m = createMatch(seed);
  for (const [ms, cell] of moves) if (ms <= until) place(m, cell, ms);
  return m.score;
}

const load = (db, id) => db.prepare("SELECT * FROM matches WHERE id = ?").bind(id).first();
const change = async (db, sql, ...args) => (await db.prepare(sql).bind(...args).run()).meta.changes;

// فقط یه بار: برد و باخت و امتیاز رنک. مسابقه‌ی با ربات روی رنک اثر نداره.
async function finish(db, id) {
  if (!(await change(db, "UPDATE matches SET status = 'done' WHERE id = ? AND status = 'play'", id))) return;
  const m = await load(db, id);
  const bot = m.p2 === null;
  const s1 = replay(m.seed, JSON.parse(m.moves1));
  const s2 = replay(m.seed, JSON.parse(m.moves2));
  if (bot) {
    await change(db, "UPDATE matches SET delta1 = 0 WHERE id = ?", id);
    return;
  }
  // برد ۳۰ تا ۳۵، باخت ۱۰ تا ۱۵. امتیاز رنک زیر صفر نمی‌ره.
  const win = () => between(30, 35);
  const loss = () => -between(10, 15);
  const sides = [[m.p1, s1, s2, "delta1"], [m.p2, s2, s1, "delta2"]];
  for (const [player, mine, theirs, column] of sides) {
    const want = mine > theirs ? win() : mine < theirs ? loss() : 0;
    const { rating } = await db.prepare("SELECT rating FROM players WHERE id = ?").bind(player).first();
    const delta = Math.max(want, -rating);
    await change(db, "UPDATE players SET rating = rating + ?, wins = wins + ? WHERE id = ?",
      delta, mine > theirs ? 1 : 0, player);
    await change(db, `UPDATE matches SET ${column} = ? WHERE id = ?`, delta, id);
  }
}

// وضعیت مسابقه از دید بازیکن [me].
async function view(db, m, me, now) {
  if (m.status === "wait") return { id: m.id, status: "wait" };
  const first = m.p1 === me.id;
  const bot = m.p2 === null;
  const elapsed = now - m.start_at;
  const theirMoves = JSON.parse(first ? m.moves2 : m.moves1);
  let opponent = { name: `ربات ${levelOf(m.seed).name}`, bot: true };
  if (!bot) {
    const other = await db.prepare("SELECT name FROM players WHERE id = ?").bind(first ? m.p2 : m.p1).first();
    opponent = { name: other.name, bot: false };
  }
  opponent.score = replay(m.seed, theirMoves, bot ? elapsed : DURATION);
  const you = replay(m.seed, JSON.parse(first ? m.moves1 : m.moves2));
  const out = { id: m.id, status: m.status, seed: m.seed, startsIn: m.start_at - now,
    opponent, you: { score: you } };
  if (m.status === "done") {
    const delta = first ? m.delta1 : m.delta2;
    const outcome = you > opponent.score ? "win" : you < opponent.score ? "loss" : "draw";
    // bonus به امتیاز کل توی گوشی اضافه می‌شه: برنده دو برابر.
    out.result = { outcome, delta, bonus: Math.max(0, you) * (outcome === "win" ? 2 : 1) };
  }
  return out;
}

async function find(db, me, body, now) {
  // با امتیاز منفی ممکنه کسی که به آرنای ۳ رسیده بیاد پایین‌تر؛ قله هم قبوله.
  if (Math.max(me.score, Number(body?.peak) || 0) < UNLOCK_SCORE) return { error: "locked", code: 403 };
  // مسابقه‌ی نیمه‌کاره‌ی خودش: یا ادامه‌اش یا بستنش (فرار کردن باخت رو پاک نمی‌کنه).
  const { results: open } = await db
    .prepare("SELECT * FROM matches WHERE (p1 = ? OR p2 = ?) AND status != 'done'").bind(me.id, me.id).all();
  for (const m of open) {
    if (m.status === "wait") await change(db, "DELETE FROM matches WHERE id = ? AND status = 'wait'", m.id);
    else if (now - m.start_at >= GIVE_UP) await finish(db, m.id);
    else return view(db, m, me, now);
  }
  await change(db, "DELETE FROM matches WHERE seen_at < ? AND status != 'play'", now - 86400000);

  const id = crypto.randomUUID();
  const seed = crypto.getRandomValues(new Uint32Array(1))[0] || 1;
  if (body?.mode === "casual") {
    await change(db,
      "INSERT INTO matches (id, seed, p1, status, seen_at, start_at, moves2) VALUES (?, ?, ?, 'play', ?, ?, ?)",
      id, seed, me.id, now, now + COUNTDOWN, JSON.stringify(botMoves(seed)));
    return view(db, await load(db, id), me, now);
  }

  const waiting = await db
    .prepare("SELECT id FROM matches WHERE status = 'wait' AND seen_at > ? AND p1 != ? ORDER BY seen_at LIMIT 1")
    .bind(now - ALIVE, me.id).first();
  if (waiting && (await change(db,
    "UPDATE matches SET p2 = ?, status = 'play', start_at = ? WHERE id = ? AND status = 'wait'",
    me.id, now + COUNTDOWN, waiting.id))) {
    return view(db, await load(db, waiting.id), me, now);
  }
  await change(db, "INSERT INTO matches (id, seed, p1, status, seen_at) VALUES (?, ?, ?, 'wait', ?)",
    id, seed, me.id, now);
  return { id, status: "wait" };
}

// حرکت‌های تازه فقط وقتی قبول می‌شه که ادامه‌ی قبلی‌ها باشه و از آینده نباشه.
function accept(stored, sent, elapsed) {
  if (!Array.isArray(sent) || sent.length < stored.length || sent.length > MAX_MOVES) return null;
  for (let i = 0; i < sent.length; i++) {
    const move = sent[i];
    if (!Array.isArray(move) || move.length !== 2 || !move.every(Number.isInteger)) return null;
    if (i < stored.length && (move[0] !== stored[i][0] || move[1] !== stored[i][1])) return null;
    if (move[0] < 0 || move[0] > elapsed + SLACK) return null;
  }
  return sent;
}

async function state(db, me, body, now) {
  let m = await load(db, String(body?.id));
  if (!m || (m.p1 !== me.id && m.p2 !== me.id)) return { error: "no_match", code: 404 };

  if (m.status === "wait") {
    await change(db, "UPDATE matches SET seen_at = ? WHERE id = ? AND status = 'wait'", now, m.id);
    return view(db, await load(db, m.id), me, now);
  }

  if (m.status === "play") {
    const side = m.p1 === me.id ? 1 : 2;
    const elapsed = now - m.start_at;
    const stored = JSON.parse(m[`moves${side}`]);
    const moves = accept(stored, body?.moves ?? stored, elapsed);
    const final = body?.final === true && elapsed >= DURATION - SLACK ? 1 : m[`final${side}`];
    if (moves && (moves.length !== stored.length || final !== m[`final${side}`])) {
      await change(db, `UPDATE matches SET moves${side} = ?, final${side} = ? WHERE id = ? AND status = 'play'`,
        JSON.stringify(moves), final, m.id);
      m = await load(db, m.id);
    }
    if ((m.final1 && (m.p2 === null || m.final2)) || elapsed >= GIVE_UP) {
      await finish(db, m.id);
      m = await load(db, m.id);
    }
  }
  return view(db, m, me, now);
}

export async function ranked(path, db, me, body, now = Date.now()) {
  if (path === "/ranked/find") return find(db, me, body, now);
  if (path === "/ranked/state") return state(db, me, body, now);
  if (path === "/ranked/cancel") {
    await change(db, "DELETE FROM matches WHERE p1 = ? AND status = 'wait'", me.id);
    return { ok: true };
  }
  return { error: "not_found", code: 404 };
}

export async function rankBoard(db, me, top) {
  const { results } = await db
    .prepare("SELECT name, rating, wins FROM players WHERE rating > 0 OR wins > 0 ORDER BY rating DESC, wins DESC, id LIMIT ?")
    .bind(top).all();
  let mine = null;
  if (me) {
    const r = await db.prepare("SELECT rating, wins FROM players WHERE id = ?").bind(me.id).first();
    const { ahead } = await db
      .prepare("SELECT COUNT(*) AS ahead FROM players WHERE rating > ? OR (rating = ? AND wins > ?)")
      .bind(r.rating, r.rating, r.wins).first();
    mine = { name: me.name, rating: r.rating, wins: r.wins, rank: ahead + 1 };
  }
  return { top: results, me: mine };
}
