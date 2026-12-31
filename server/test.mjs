// تست محلی سرور با SQLite خود Node:  node server/test.mjs
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import worker from "./dist/worker.js";
import { botMoves } from "./match.js";

const sqlite = new DatabaseSync(":memory:");
for (const file of ["./schema.sql", "./schema_ranked.sql", "./schema_rename.sql"]) {
  sqlite.exec(readFileSync(new URL(file, import.meta.url), "utf8"));
}
const DB = {
  prepare(sql) {
    const make = (args) => ({
      bind: (...a) => make(a),
      first: async () => sqlite.prepare(sql).get(...args) ?? null,
      all: async () => ({ results: sqlite.prepare(sql).all(...args) }),
      run: async () => ({ meta: { changes: Number(sqlite.prepare(sql).run(...args).changes) } }),
    });
    return make([]);
  },
};

async function call(path, body, token) {
  const res = await worker.fetch(new Request("https://x" + path, {
    method: body === undefined ? "GET" : "POST",
    headers: token ? { Authorization: "Bearer " + token } : {},
    body: body === undefined ? undefined : JSON.stringify(body),
  }), { DB });
  return [res.status, await res.json()];
}

const [, ali] = await call("/join", { name: "علیرضا" });
assert.ok(ali.token);
assert.equal((await call("/join", { name: "علي‌ رضا" }))[0], 409);
assert.equal((await call("/join", { name: "a" }))[0], 400);
assert.equal((await call("/join", { name: "<b>x</b>" }))[0], 400);
assert.equal((await call("/score", { score: 5 }, "wrong"))[0], 401);
assert.equal((await call("/score", { score: 1.5 }, ali.token))[0], 400);
assert.equal((await call("/score", { score: 1000000 }, ali.token))[0], 400);

await call("/score", { score: 100 }, ali.token);
for (let i = 0; i < 12; i++) {
  const [, p] = await call("/join", { name: "player" + i });
  await call("/score", { score: 200 + i }, p.token);
}
const [, b] = await call("/board", undefined, ali.token);
assert.equal(b.top.length, 10);
assert.equal(b.top[0].score, 211);
assert.deepEqual(b.me, { name: "علیرضا", score: 100, rank: 13, renameIn: 0 });
assert.equal((await call("/board"))[1].me, null);
// ranked: ساعت ساختگی
let clock = 1_000_000;
Date.now = () => clock;
const join = async (name, score) => {
  const [, p] = await call("/join", { name });
  await call("/score", { score }, p.token);
  return p.token;
};
const post = async (path, body, token) => (await call(path, body, token))[1];
const rating = async (token) => (await call("/board", undefined, token))[1].ranked.me;

assert.equal((await call("/ranked/find", {}, await join("newbie", 1999)))[0], 403);
assert.equal((await call("/ranked/find", {}, "nope"))[0], 401);

// دو تا آدم
const p1 = await join("ranker a", 2500);
const p2 = await join("ranker b", 2500);
const wait = await post("/ranked/find", {}, p1);
assert.equal(wait.status, "wait");
clock += 1000;
const joined = await post("/ranked/find", {}, p2);
assert.equal(joined.id, wait.id);
assert.equal(joined.opponent.name, "ranker a");
assert.equal(joined.startsIn, 4000);
clock += 4000 + 20000;
const mine = botMoves(joined.seed).filter(([ms]) => ms <= 20000);
let s = await post("/ranked/state", { id: wait.id, moves: mine }, p1);
assert.ok(s.you.score > 0);
assert.equal((await post("/ranked/state", { id: wait.id, moves: [] }, p2)).opponent.score, s.you.score);
// حرکت از آینده قبول نمی‌شه.
assert.equal((await post("/ranked/state", { id: wait.id, moves: [[59000, 1]] }, p2)).you.score, 0);
clock += 40000;
await post("/ranked/state", { id: wait.id, moves: mine, final: true }, p1);
s = await post("/ranked/state", { id: wait.id, moves: [], final: true }, p2);
assert.equal(s.status, "done");
assert.deepEqual([s.result.outcome, s.result.delta, s.result.bonus], ["loss", 0, 0]);
s = await post("/ranked/state", { id: wait.id }, p1);
assert.equal(s.result.outcome, "win");
assert.ok(s.result.delta >= 30 && s.result.delta <= 35);
assert.equal(s.result.bonus, s.you.score * 2);
assert.equal((await rating(p1)).wins, 1);
assert.equal((await rating(p1)).rank, 1);
// دوباره پرسیدن چیزی اضافه نمی‌کنه.
await post("/ranked/state", { id: wait.id, final: true }, p1);
assert.equal((await rating(p1)).rating, s.result.delta);

// کژوال: فوری با ربات، بدون اثر روی رنک.
const before = await rating(p1);
const solo = await post("/ranked/find", { mode: "casual" }, p1);
assert.equal(solo.status, "play");
assert.equal(solo.opponent.bot, true);
assert.match(solo.opponent.name, /^ربات (ضعیف|متوسط|قوی)$/);
clock += 120000;
const over = await post("/ranked/state", { id: solo.id, final: true }, p1);
assert.equal(over.status, "done");
assert.equal(over.result.delta, 0);
assert.deepEqual(await rating(p1), before);
// رنک هیچ‌وقت ربات نمی‌شه.
const lonely = await post("/ranked/find", {}, p1);
clock += 60000;
assert.equal((await post("/ranked/state", { id: lonely.id, waited: 60000 }, p1)).status, "wait");
await post("/ranked/cancel", {}, p1);
const fallen = await join("fallen", 1990);
assert.equal((await post("/ranked/find", { peak: 2004 }, fallen)).status, "wait");
await post("/ranked/cancel", {}, fallen);

// تغییر اسم
assert.equal((await call("/rename", { name: "ranker b" }, p1))[0], 409);
const [code, renamed] = await call("/rename", { name: "قهرمان" }, p1);
assert.equal(code, 200);
assert.equal(renamed.me.name, "قهرمان");
assert.equal(renamed.me.renameIn, 7 * 86400000);
assert.equal(renamed.ranked.me.rating, before.rating);
assert.equal((await call("/rename", { name: "دوباره" }, p1))[0], 429);
clock += 7 * 86400000;
assert.equal((await call("/rename", { name: "دوباره" }, p1))[0], 200);
console.log("ok");
