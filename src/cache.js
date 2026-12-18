const Redis = require("ioredis");

const enabled = process.env.CACHE_ENABLED === "true";
const ttl = Number(process.env.CACHE_TTL_SECONDS || 30);

const redis = enabled
  ? new Redis({
      host: process.env.REDIS_HOST || "localhost",
      port: Number(process.env.REDIS_PORT || 6379),
      // Якщо Redis недоступний, команда одразу завершується помилкою,
      // і запит обслуговує база, а не чекає на кеш.
      enableOfflineQueue: false,
      maxRetriesPerRequest: 1,
      commandTimeout: 500,
    })
  : null;

if (redis) {
  redis.on("error", (err) => console.error("Redis error:", err.message));
}

// Cache-aside: кеш -> (промах) база -> запис у кеш із терміном дії.
async function cacheAside(key, load) {
  if (!redis) return { value: await load(), status: "OFF" };

  try {
    const cached = await redis.get(key);
    if (cached !== null) return { value: JSON.parse(cached), status: "HIT" };
  } catch (err) {
    console.error("Cache read failed:", err.message);
  }

  const value = await load();
  try {
    await redis.set(key, JSON.stringify(value), "EX", ttl);
  } catch (err) {
    console.error("Cache write failed:", err.message);
  }
  return { value, status: "MISS" };
}

// Інвалідація після запису. Якщо вона не вдалася, дані оновляться після TTL.
async function invalidate(key) {
  if (!redis) return;
  try {
    await redis.del(key);
  } catch (err) {
    console.error("Cache invalidation failed:", err.message);
  }
}

function closeCache() {
  if (redis) redis.disconnect();
}

module.exports = { cacheAside, invalidate, closeCache };
