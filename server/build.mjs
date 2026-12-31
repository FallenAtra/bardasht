// سه تا فایل رو یکی می‌کنه که بشه یه‌جا توی ویرایشگر Cloudflare پیست کرد.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";

const read = (name) => readFileSync(new URL(name, import.meta.url), "utf8").replace(/^import .*\n/gm, "");
const parts = [read("./match.js"), read("./ranked.js")].map((t) => t.replace(/^export /gm, ""));
mkdirSync(new URL("./dist/", import.meta.url), { recursive: true });
writeFileSync(new URL("./dist/worker.js", import.meta.url),
  "// ساخته‌شده با server/build.mjs؛ دستی تغییرش نده.\n" + [...parts, read("./worker.js")].join("\n"));
