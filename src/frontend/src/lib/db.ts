import { Pool, type PoolConfig } from "pg";

const globalForPg = globalThis as typeof globalThis & { pgPool?: Pool };

function poolConfig(connectionString: string): PoolConfig {
  const url = new URL(connectionString);
  const sslmode = url.searchParams.get("sslmode");
  url.searchParams.delete("sslmode");

  return {
    connectionString: url.toString(),
    max: 5,
    ssl:
      sslmode === "require" || sslmode === "verify-ca" || sslmode === "verify-full"
        ? { rejectUnauthorized: false }
        : undefined,
  };
}

export function getPool(): Pool {
  const connectionString = process.env.DATABASE_URL;
  if (!connectionString) {
    throw new Error("DATABASE_URL is required");
  }

  if (!globalForPg.pgPool) {
    globalForPg.pgPool = new Pool(poolConfig(connectionString));
  }

  return globalForPg.pgPool;
}
