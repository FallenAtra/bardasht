// تست محلی سرور با SQLite خود Node:  node server/test.mjs
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import worker from "./worker.js";

const sqlite = new DatabaseSync(":memory:");
sqlite.exec(readFileSync(new URL("./schema.sql", import.meta.url), "utf8"));
const DB = {
  prepare(sql) {
    const make = (args) => ({
      bind: (...a) => make(a),
      first: async () => sqlite.prepare(sql).get(...args) ?? null,
      all: async () => ({ results: sqlite.prepare(sql).all(...args) }),
      run: async () => sqlite.prepare(sql).run(...args),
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
assert.deepEqual(b.me, { name: "علیرضا", score: 100, rank: 13 });
assert.equal((await call("/board"))[1].me, null);
console.log("ok");
