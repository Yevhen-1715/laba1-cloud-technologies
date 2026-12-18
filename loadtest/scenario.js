// Профіль "мало записів, багато читань": 1 запис і 9 читань за ітерацію.
import http from "k6/http";
import { check, sleep } from "k6";
import { Rate } from "k6/metrics";

const BASE = __ENV.BASE_URL.replace(/\/$/, "");
const VUS = Number(__ENV.VUS || 50);
const JSON_HEADERS = { "Content-Type": "application/json" };

const cacheHits = new Rate("cache_hits");

export const options = {
  setupTimeout: "5m",
  scenarios: {
    users: {
      executor: "ramping-vus",
      startVUs: 0,
      stages: [
        { duration: __ENV.RAMP_UP || "2m", target: VUS },
        { duration: __ENV.STEADY || "5m", target: VUS },
        { duration: __ENV.RAMP_DOWN || "2m", target: 0 },
      ],
    },
  },
  // Фільтр scenario:users відкидає реєстрацію та вхід, які виконує setup().
  thresholds: {
    "http_req_failed{scenario:users}": ["rate<0.01"],
    "http_req_duration{scenario:users}": ["max>=0"],
    "http_reqs{scenario:users}": ["count>=0"],
  },
  summaryTrendStats: ["avg", "p(50)", "p(95)", "p(99)", "max"],
};

// Один раз перед тестом: реєструє окремого користувача для кожного VU.
export function setup() {
  const run = Date.now();
  const tokens = [];
  for (let i = 1; i <= VUS; i += 1) {
    const user = JSON.stringify({ email: `loadtest-${run}-${i}@example.com`, password: `pw-${run}-${i}` });
    const registered = http.post(`${BASE}/auth/register`, user, { headers: JSON_HEADERS });
    if (registered.status !== 201) throw new Error(`Реєстрація: ${registered.status}`);
    const login = http.post(`${BASE}/auth/login`, user, { headers: JSON_HEADERS });
    if (login.status !== 200) throw new Error(`Вхід: ${login.status}`);
    tokens.push(login.json("token"));
  }
  return { tokens };
}

export default function ({ tokens }) {
  const headers = { ...JSON_HEADERS, Authorization: `Bearer ${tokens[(__VU - 1) % tokens.length]}` };

  // Параметр name групує запити з різними id в одну метрику.
  const read = (path, name) => {
    const res = http.get(`${BASE}${path}`, { headers, tags: { name } });
    check(res, { "читання: 200": (r) => r.status === 200 });
    sleep(0.1);
    return res;
  };

  const created = http.post(
    `${BASE}/notes`,
    JSON.stringify({ title: `Нотатка VU ${__VU}`, body: "Текст нотатки. ".repeat(10) }),
    { headers, tags: { name: "POST /notes" } },
  );
  if (!check(created, { "запис: 201": (r) => r.status === 201 })) {
    sleep(1);
    return;
  }

  // 9 читань: щойно створена нотатка, 5 разів список, 2 випадкові нотатки, дані автора.
  read(`/notes/${created.json("id")}`, "GET /notes/:id");
  for (let i = 0; i < 5; i += 1) {
    const list = read("/notes", "GET /notes");
    const status = list.headers["X-Cache"];
    if (status === "HIT" || status === "MISS") cacheHits.add(status === "HIT");
    if (i < 2) {
      const notes = list.status === 200 ? list.json() : [];
      const id = notes.length ? notes[Math.floor(Math.random() * notes.length)].id : created.json("id");
      read(`/notes/${id}`, "GET /notes/:id");
    }
  }
  read("/users/me", "GET /users/me");
}

export function handleSummary(data) {
  const m = data.metrics;
  if (!m["http_reqs{scenario:users}"]) return { stdout: "\nТест не почався: помилка в setup()\n" };
  const d = m["http_req_duration{scenario:users}"].values;
  const reqs = m["http_reqs{scenario:users}"].values;
  const ms = (v) => `${v.toFixed(1)} мс`;
  const lines = [
    `Максимум користувачів: ${VUS}`,
    `Запитів:               ${reqs.count}`,
    `Запитів за секунду:    ${reqs.rate.toFixed(1)}`,
    `Частка помилок:        ${(m["http_req_failed{scenario:users}"].values.rate * 100).toFixed(2)} %`,
    `Латентність p50:       ${ms(d["p(50)"])}`,
    `Латентність p95:       ${ms(d["p(95)"])}`,
    `Латентність p99:       ${ms(d["p(99)"])}`,
    `Влучань у кеш:         ${m.cache_hits ? `${(m.cache_hits.values.rate * 100).toFixed(1)} %` : "кеш вимкнено"}`,
  ];
  return {
    stdout: `\n${lines.join("\n")}\n`,
    "/loadtest/results/summary.json": JSON.stringify(data, null, 2),
  };
}
