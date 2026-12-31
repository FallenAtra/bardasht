// node server/match_test.mjs          تست قانون‌ها و ربات
// node server/match_test.mjs --write  ساخت دوباره‌ی نمونه‌های مشترک با Dart
import assert from "node:assert/strict";
import { readFileSync, writeFileSync } from "node:fs";
import { botMoves, createMatch, place, DURATION, LEVELS } from "./match.js";

const file = new URL("../test/fixtures/match_vectors.json", import.meta.url);

let state = 12345;
const random = () => (state = (state * 48271) % 2147483647) / 2147483647;

function run(seed, moves) {
  const m = createMatch(seed);
  const gains = moves.map(([ms, cell]) => place(m, cell, ms));
  return { seed, moves, gains, score: m.score };
}

function vectors() {
  state = 12345;
  const out = [];
  for (const seed of [1, 42, 987654321, 4294967295]) out.push(run(seed, botMoves(seed, random)));
  // کوبیدن تند و رندوم، که قفل فعال شه.
  for (const seed of [7, 99]) {
    const moves = [];
    for (let ms = 0; ms < DURATION + 2000; ms += 250) moves.push([ms, Math.floor(random() * 25)]);
    out.push(run(seed, moves));
  }
  return out;
}

const data = vectors();
if (process.argv.includes("--write")) writeFileSync(file, JSON.stringify(data));
assert.deepEqual(JSON.parse(readFileSync(file, "utf8")), data);

// قفل: دو منفی پشت هم، بعد سه ثانیه هیچ حرکتی قبول نمی‌شه.
let locked = 0;
for (let seed = 1; seed < 200 && !locked; seed++) {
  const m = createMatch(seed);
  for (let ms = 0; ms < 20000; ms += 200) {
    place(m, m.cells.findIndex((c) => !c), ms);
    if (m.lockedUntil > ms) {
      locked = ms;
      const free = m.cells.findIndex((c) => !c);
      assert.equal(place(m, free, m.lockedUntil - 1), null);
      assert.notEqual(place(m, free, m.lockedUntil), null);
      break;
    }
  }
}
assert.ok(locked, "قفل هیچ‌وقت فعال نشد");

const scores = [], spam = [];
for (let i = 0; i < 2000; i++) {
  scores.push(run(i + 1, botMoves(i + 1, random)).score);
  const moves = [];
  for (let ms = 0; ms < DURATION; ms += 300) moves.push([ms, Math.floor(random() * 25)]);
  spam.push(run(i + 1, moves).score);
}
const mean = (a) => Math.round(a.reduce((x, y) => x + y) / a.length);
console.log("ok  bot:", mean(scores), Math.min(...scores), Math.max(...scores), " spam:", mean(spam), Math.max(...spam));
for (const level of LEVELS) {
  const list = [];
  for (let i = 0; i < 1000; i++) list.push(run(i + 1, botMoves(i + 1, random, level)).score);
  console.log(level.name, mean(list), Math.min(...list), Math.max(...list));
}
