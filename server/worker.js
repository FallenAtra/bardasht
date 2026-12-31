// لیدربورد «برداشت» روی Cloudflare Workers + D1 (اتصال دیتابیس با اسم DB).
// POST /join  {name}          → {token, name}
// POST /score {score}         → برد  (توکن توی هدر Authorization)
// POST /rename {name}         → برد  (هر ۷ روز یه بار؛ آمار دست نمی‌خوره)
// GET  /board                 → {top: [{name, score}], me: {name, score, rank} | null,
//                                 ranked: {top: [{name, rating, wins}], me}}
// POST /ranked/find | state | cancel  → server/ranked.js
//
// بعد از هر تغییر: node server/build.mjs و پیست کردن server/dist/worker.js توی Cloudflare.
import { rankBoard, ranked } from "./ranked.js";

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
