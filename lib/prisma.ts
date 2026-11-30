import { PrismaClient } from "@/lib/generated/prisma/client";
import { PrismaNeon } from "@prisma/adapter-neon";
import { getRequestExecutionContext } from "vinext/shims/request-context";
import { env } from "@/lib/env";

function createPrismaClient() {
  const adapter = new PrismaNeon({ connectionString: env.DATABASE_URL });

  return new PrismaClient({ adapter });
}

/**
 * Cloudflare Workers bindet I/O-Objekte (hier: die WebSocket-Verbindungen des
 * Neon-Pools) an den Request, in dem sie erzeugt wurden. Wird derselbe Client
 * im nächsten Request weiterverwendet, bricht die Anfrage mit
 * "Cannot perform I/O on behalf of a different request" ab.
 *
 * Deshalb bekommt jeder Request seinen eigenen Client. Der
 * ExecutionContext ist pro Request eindeutig und eignet sich als WeakMap-Key:
 * Sobald der Request vorbei ist, kann der Client (und damit der Pool)
 * eingesammelt werden.
 */
const requestClients = new WeakMap<object, PrismaClient>();

// Node-Laufzeit (Build, Prisma-Seed, `vite preview`): Dort ist ein geteilter
// Client unproblematisch und ausdrücklich gewünscht.
let nodeClient: PrismaClient | null = null;

function getPrismaClient(): PrismaClient {
  const executionContext = getRequestExecutionContext();

  if (executionContext) {
    const existing = requestClients.get(executionContext);
    if (existing) {
      return existing;
    }

    const client = createPrismaClient();
    requestClients.set(executionContext, client);
    return client;
  }

  nodeClient ??= createPrismaClient();
  return nodeClient;
}

/**
 * Proxy, damit der restliche Code weiterhin `prisma.user.findMany()` etc.
 * schreiben kann, während intern pro Request der passende Client gewählt wird.
 */
export const prisma = new Proxy({} as PrismaClient, {
  get(_target, property) {
    const client = getPrismaClient();
    const value = Reflect.get(client, property, client);

    return typeof value === "function" ? value.bind(client) : value;
  },
});
