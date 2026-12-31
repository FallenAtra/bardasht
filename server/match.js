// قانون‌های مسابقه‌ی ranked. همین‌ها توی lib/features/game/ranked_match.dart هم
// هست و test/fixtures/match_vectors.json یکی بودنشون رو چک می‌کنه.

export const DURATION = 60000; // کل مسابقه
export const WINDOW = 3000; // دو امتیاز منفی توی این بازه...
export const LOCK = 3000; // ...این‌قدر جدول رو قفل می‌کنه
const SIZE = 5;

// ترتیب مهمه؛ مسکونی سه بار، مثل بازی casual.
const BAG = ["home", "shop", "park", "school", "factory", "home", "home"];

const RULES = {
  "home,home": 1, "home,shop": 2, "home,park": 3, "home,school": 3, "home,factory": -4,
  "shop,shop": 2, "shop,park": 1, "shop,school": -1, "shop,factory": 1,
  "park,school": 2, "park,factory": 2, "school,factory": -4, "factory,factory": 3,
};
export const adjacency = (a, b) => RULES[`${a},${b}`] ?? RULES[`${b},${a}`] ?? 0;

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

export function createMatch(seed) {
  const m = { rng: seed >>> 0 || 1, cells: Array(SIZE * SIZE).fill(null), score: 0,
    negatives: [], lockedUntil: 0, lastMs: 0 };
  m.next = draw(m);
  m.after = draw(m);
  return m;
}

const gainAt = (m, i) =>
  neighbours(i).reduce((sum, n) => sum + (m.cells[n] ? adjacency(m.next, m.cells[n]) : 0), 0);

// خروجی امتیاز حرکت، یا null اگه قبول نشد.
export function place(m, i, ms) {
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

// حرکت‌های ربات برای کل مسابقه: [[ms, خونه], ...]. خوب بازی می‌کنه ولی گاهی اشتباه.
export function botMoves(seed, random = Math.random) {
  const m = createMatch(seed);
  const mistake = 0.2 + random() * 0.25;
  const moves = [];
  let ms = 0;
  for (;;) {
    ms = Math.max(ms + 1400 + Math.floor(random() * 1200), m.lockedUntil);
    if (ms >= DURATION) return moves;
    const free = m.cells.map((c, i) => (c ? -1 : i)).filter((i) => i >= 0);
    let cell = free[Math.floor(random() * free.length)];
    if (random() >= mistake) {
      for (const i of free) if (gainAt(m, i) > gainAt(m, cell)) cell = i;
    }
    place(m, cell, ms);
    moves.push([ms, cell]);
  }
}
