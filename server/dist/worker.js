// ساخته‌شده با server/build.mjs؛ دستی تغییرش نده.
// قانون‌های مسابقه‌ی ranked. همین‌ها توی lib/features/game/ranked_match.dart هم
// هست و test/fixtures/match_vectors.json یکی بودنشون رو چک می‌کنه.

const DURATION = 60000; // کل مسابقه
const WINDOW = 3000; // دو امتیاز منفی توی این بازه...
const LOCK = 3000; // ...این‌قدر جدول رو قفل می‌کنه
const SIZE = 5;

// ترتیب مهمه؛ مسکونی سه بار، مثل بازی casual.
const BAG = ["home", "shop", "park", "school", "factory", "home", "home"];

const RULES = {
  "home,home": 1, "home,shop": 2, "home,park": 3, "home,school": 3, "home,factory": -4,
  "shop,shop": 2, "shop,park": 1, "shop,school": -1, "shop,factory": 1,
  "park,school": 2, "park,factory": 2, "school,factory": -4, "factory,factory": 3,
};
const adjacency = (a, b) => RULES[`${a},${b}`] ?? RULES[`${b},${a}`] ?? 0;

const neighbours = (i) => {
  const row = Math.floor(i / SIZE), col = i % SIZE, out = [];
  if (row > 0) out.push(i - SIZE);
  if (row < SIZE - 1) out.push(i + SIZE);
  if (col > 0) out.push(i - 1);
  if (col < SIZE - 1) out.push(i + 1);
  return out;
};

// xorshift32: توی Dart و JS دقیقاً یه دنباله می‌ده.
function draw(m) {
  let x = m.rng;
  x = (x ^ (x << 13)) >>> 0;
  x = (x ^ (x >>> 17)) >>> 0;
  x = (x ^ (x << 5)) >>> 0;
  m.rng = x;
  return BAG[x % BAG.length];
}

function createMatch(seed) {
  const m = { rng: seed >>> 0 || 1, cells: Array(SIZE * SIZE).fill(null), score: 0,
    negatives: [], lockedUntil: 0, lastMs: 0 };
  m.next = draw(m);
  m.after = draw(m);
  return m;
}

const gainAt = (m, i) =>
  neighbours(i).reduce((sum, n) => sum + (m.cells[n] ? adjacency(m.next, m.cells[n]) : 0), 0);

// خروجی امتیاز حرکت، یا null اگه قبول نشد.
function place(m, i, ms) {
  if (!Number.isInteger(i) || i < 0 || i >= m.cells.length || !Number.isInteger(ms)) return null;
  if (ms < m.lastMs || ms >= DURATION || ms < m.lockedUntil || m.cells[i]) return null;
  const gain = gainAt(m, i);
  m.cells[i] = m.next;
  m.score += gain;
  m.lastMs = ms;
  if (gain < 0) {
    m.negatives = [...m.negatives.filter((t) => ms - t <= WINDOW), ms];
    if (m.negatives.length >= 2) {
      m.lockedUntil = ms + LOCK;
      m.negatives = [];
    }
  }
  if (m.cells.every(Boolean)) m.cells.fill(null); // جدول جدید
  m.next = m.after;
  m.after = draw(m);
  return gain;
}

// سه سطح ربات: فاصله‌ی دو حرکت (میلی‌ثانیه)، احتمال حرکت رندوم و اینکه
// قطعه‌ی بعدی رو هم حساب می‌کنه یا نه.
const LEVELS = [
  { name: "ضعیف", min: 1500, max: 2600, mistake: 0.3, ahead: false },
  { name: "متوسط", min: 1200, max: 1900, mistake: 0.12, ahead: false },
  { name: "قوی", min: 900, max: 1400, mistake: 0.03, ahead: true },
];
// سطح از seed درمیاد، پس رندومه و لازم نیست جدا ذخیره شه.
const levelOf = (seed) => LEVELS[(seed >>> 0) % LEVELS.length];

// ارزش یه خونه از نظر ربات.
function value(m, i, ahead) {
  const gain = gainAt(m, i);
  if (!ahead) return gain;
  // بهترین جای قطعه‌ی بعدی، اگه این یکی اینجا بره.
  const tile = m.next;
  m.cells[i] = tile;
  m.next = m.after;
  let best = -8;
  for (let j = 0; j < m.cells.length; j++) if (!m.cells[j]) best = Math.max(best, gainAt(m, j));
  m.next = tile;
  m.cells[i] = null;
  return gain + 0.7 * Math.max(best, 0);
}

// حرکت‌های ربات برای کل مسابقه: [[ms, خونه], ...].
function botMoves(seed, random = Math.random, level = levelOf(seed)) {
  const m = createMatch(seed);
  const moves = [];
  let ms = 0;
  for (;;) {
    ms = Math.max(ms + level.min + Math.floor(random() * (level.max - level.min)), m.lockedUntil);
    if (ms >= DURATION) return moves;
    const free = m.cells.map((c, i) => (c ? -1 : i)).filter((i) => i >= 0);
    let cell = free[Math.floor(random() * free.length)];
    if (random() >= level.mistake) {
      let best = value(m, cell, level.ahead);
      for (const i of free) {
        const v = value(m, i, level.ahead);
        if (v > best) [best, cell] = [v, i];
      }
    }
    place(m, cell, ms);
    moves.push([ms, cell]);
  }
}

// مسابقه: کژوال (با ربات، بدون امتیاز رنک) و رنک (فقط آدم با آدم). گوشی هر حدود ۱ ثانیه همه‌ی حرکت‌هاش رو می‌فرسته؛ امتیاز
// رو سرور خودش از روی حرکت‌ها حساب می‌کنه.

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

async function ranked(path, db, me, body, now = Date.now()) {
  if (path === "/ranked/find") return find(db, me, body, now);
  if (path === "/ranked/state") return state(db, me, body, now);
  if (path === "/ranked/cancel") {
    await change(db, "DELETE FROM matches WHERE p1 = ? AND status = 'wait'", me.id);
    return { ok: true };
  }
  return { error: "not_found", code: 404 };
}

async function rankBoard(db, me, top) {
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

// لیدربورد «برداشت» روی Cloudflare Workers + D1 (اتصال دیتابیس با اسم DB).
// POST /join  {name}          → {token, name}
// POST /score {score}         → برد  (توکن توی هدر Authorization)
// POST /rename {name}         → برد  (هر ۷ روز یه بار؛ آمار دست نمی‌خوره)
// GET  /board                 → {top: [{name, score}], me: {name, score, rank} | null,
//                                 ranked: {top: [{name, rating, wins}], me}}
// POST /ranked/find | state | cancel  → server/ranked.js
//
// بعد از هر تغییر: node server/build.mjs و پیست کردن server/dist/worker.js توی Cloudflare.

const MAX_SCORE = 999999;
const TOP = 10;
const RENAME_EVERY = 7 * 86400000;
const renameAt = (p) => (p.renamed_at ? p.renamed_at + RENAME_EVERY : 0);

const fail = (status, error) => Response.json({ error }, { status });

// «علی‌رضا»، «علي رضا» و «علیرضا» یه اسم حساب می‌شن.
const nameKey = (name) =>
  name.replace(/ي/g, "ی").replace(/ك/g, "ک").replace(/[\s\u200c_.\-]/g, "").toLowerCase();

function cleanName(raw) {
  if (typeof raw !== "string") return null;
  const name = raw.normalize("NFC").trim().replace(/\s+/g, " ");
  const ok = /^[\p{L}\p{N} _.\-\u200c]{3,20}$/u.test(name) && nameKey(name).length >= 3;
  return ok ? name : null;
}

async function hash(token) {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  return [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function player(request, db) {
  const token = (request.headers.get("Authorization") || "").replace("Bearer ", "");
  if (!token) return null;
  return db.prepare("SELECT id, name, score, updated_at, renamed_at FROM players WHERE token_hash = ?")
    .bind(await hash(token)).first();
}

async function board(db, me) {
  const { results } = await db
    .prepare("SELECT name, score FROM players ORDER BY score DESC, updated_at LIMIT ?")
    .bind(TOP).all();
  let mine = null;
  if (me) {
    // مساوی‌ها: هر کی زودتر به اون امتیاز رسیده بالاتره.
    const { ahead } = await db
      .prepare("SELECT COUNT(*) AS ahead FROM players WHERE score > ? OR (score = ? AND updated_at < ?)")
      .bind(me.score, me.score, me.updated_at).first();
    const renameIn = Math.max(0, renameAt(me) - Date.now());
    mine = { name: me.name, score: me.score, rank: ahead + 1, renameIn };
  }
  return Response.json({ top: results, me: mine, ranked: await rankBoard(db, me, TOP) });
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname;
    const db = env.DB;
    if (path === "/") return Response.json({ ok: true, app: "bardasht" });

    if (request.method === "GET" && path === "/board") {
      return board(db, await player(request, db));
    }
    if (request.method !== "POST") return fail(404, "not_found");

    let body;
    try {
      body = await request.json();
    } catch {
      return fail(400, "bad_json");
    }

    if (path.startsWith("/ranked/")) {
      const me = await player(request, db);
      if (!me) return fail(401, "unknown_player");
      const out = await ranked(path, db, me, body);
      return out.error ? fail(out.code, out.error) : Response.json(out);
    }

    if (path === "/join") {
      const name = cleanName(body?.name);
      if (!name) return fail(400, "bad_name");
      const token = crypto.randomUUID();
      try {
        await db.prepare("INSERT INTO players (name, name_key, token_hash, updated_at) VALUES (?, ?, ?, ?)")
          .bind(name, nameKey(name), await hash(token), Date.now()).run();
      } catch (e) {
        if (String(e).includes("UNIQUE")) return fail(409, "name_taken");
        throw e;
      }
      return Response.json({ token, name });
    }

    if (path === "/rename") {
      const me = await player(request, db);
      if (!me) return fail(401, "unknown_player");
      const name = cleanName(body?.name);
      if (!name) return fail(400, "bad_name");
      if (name === me.name) return board(db, me);
      if (renameAt(me) > Date.now()) return fail(429, "too_soon");
      try {
        await db.prepare("UPDATE players SET name = ?, name_key = ?, renamed_at = ? WHERE id = ?")
          .bind(name, nameKey(name), Date.now(), me.id).run();
      } catch (e) {
        if (String(e).includes("UNIQUE")) return fail(409, "name_taken");
        throw e;
      }
      return board(db, { ...me, name, renamed_at: Date.now() });
    }

    if (path === "/score") {
      const score = body?.score;
      if (!Number.isInteger(score) || score < 0 || score > MAX_SCORE) return fail(400, "bad_score");
      const me = await player(request, db);
      if (!me) return fail(401, "unknown_player");
      // فقط وقتی عوض شده نوشته می‌شه، که سهمیه‌ی روزانه هدر نره.
      if (score !== me.score) {
        me.score = score;
        me.updated_at = Date.now();
        await db.prepare("UPDATE players SET score = ?, updated_at = ? WHERE id = ?")
          .bind(me.score, me.updated_at, me.id).run();
      }
      return board(db, me);
    }
    return fail(404, "not_found");
  },
};
