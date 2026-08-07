import type { FastifyInstance } from "fastify"
import type { WebSocket } from "@fastify/websocket"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"

// ─────────────────────────────────────────────────────────────────────────────
// WebSocket Gateway
//
// Manages connected clients and routes events from the MockAdapter
// (and future adapters) to the correct user's socket connection.
//
// Subscription model: each connected client subscribes to their own
// accountId. They only receive events relevant to their account,
// plus quote updates for instruments they are watching.
// ─────────────────────────────────────────────────────────────────────────────

export type WSEventType =
  | "order.status_changed"
  | "trade.executed"
  | "position.updated"
  | "wallet.balance_changed"
  | "quote.updated"
  | "orderbook.updated"
  | "error"

export interface WSMessage {
  event: WSEventType
  payload: Record<string, unknown>
  timestamp: string
}

interface ConnectedClient {
  socket: WebSocket
  accountId: string
  watchlist: Set<string>  // instrument symbols the client is watching
}

class WebSocketGateway {
  // accountId → set of connected sockets (user can have multiple tabs/devices)
  private clients: Map<string, Set<ConnectedClient>> = new Map()

  // Register a new connection
  addClient(accountId: string, client: ConnectedClient): void {
    if (!this.clients.has(accountId)) {
      this.clients.set(accountId, new Set())
    }
    this.clients.get(accountId)!.add(client)
  }

  // Remove on disconnect
  removeClient(accountId: string, client: ConnectedClient): void {
    this.clients.get(accountId)?.delete(client)
    if (this.clients.get(accountId)?.size === 0) {
      this.clients.delete(accountId)
    }
  }

  // Send event to all sockets belonging to a specific account
  sendToAccount(accountId: string, event: WSEventType, payload: Record<string, unknown>): void {
    const accountClients = this.clients.get(accountId)
    if (!accountClients || accountClients.size === 0) return

    const message = this.buildMessage(event, payload)

    for (const client of accountClients) {
      try {
        if (client.socket.readyState === 1) { // 1 = OPEN
          client.socket.send(message)
        }
      } catch (err) {
        console.error(`Failed to send to client for account ${accountId}:`, err)
      }
    }
  }

  // Broadcast quote update to all clients watching a symbol
  broadcastQuote(symbol: string, payload: Record<string, unknown>): void {
    const message = this.buildMessage("quote.updated", payload)

    for (const accountClients of this.clients.values()) {
      for (const client of accountClients) {
        if (client.watchlist.has(symbol) && client.socket.readyState === 1) {
          try {
            client.socket.send(message)
          } catch (err) {
            console.error(`Failed to broadcast quote for ${symbol}:`, err)
          }
        }
      }
    }
  }

  // Broadcast orderbook update to all clients watching a symbol
  broadcastOrderbook(symbol: string, payload: Record<string, unknown>): void {
    const message = this.buildMessage("orderbook.updated", payload)

    for (const accountClients of this.clients.values()) {
      for (const client of accountClients) {
        if (client.watchlist.has(symbol) && client.socket.readyState === 1) {
          try {
            client.socket.send(message)
          } catch (err) {
            console.error(`Failed to broadcast orderbook for ${symbol}:`, err)
          }
        }
      }
    }
  }

  connectedAccountCount(): number {
    return this.clients.size
  }

  private buildMessage(event: WSEventType, payload: Record<string, unknown>): string {
    const message: WSMessage = {
      event,
      payload,
      timestamp: new Date().toISOString(),
    }
    return JSON.stringify(message)
  }
}

// Singleton — one gateway for the process lifetime
export const wsGateway = new WebSocketGateway()

// ─────────────────────────────────────────────────────────────────────────────
// Fastify plugin — registers the WebSocket route and handles
// client lifecycle (connect, subscribe, disconnect)
// ─────────────────────────────────────────────────────────────────────────────

export async function websocketPlugin(app: FastifyInstance) {
  app.get("/ws", { websocket: true }, (socket, req) => {
    // Account ID comes from query param for now
    // In production this will be extracted from a verified JWT
    const accountId = (req.query as Record<string, string>).accountId

    if (!accountId) {
      socket.send(JSON.stringify({
        event: "error",
        payload: { code: EXSErrorCode.UNAUTHORIZED, message: "accountId required" },
        timestamp: new Date().toISOString(),
      }))
      socket.close()
      return
    }

    const client: ConnectedClient = {
      socket,
      accountId,
      watchlist: new Set(),
    }

    wsGateway.addClient(accountId, client)
    app.log.info(`WebSocket client connected: account=${accountId}`)

    // Send confirmation on connect
    socket.send(JSON.stringify({
      event: "order.status_changed",
      payload: { message: "Connected to EXS WebSocket gateway", accountId },
      timestamp: new Date().toISOString(),
    }))

    // Handle incoming messages from client (e.g. watchlist subscriptions)
    socket.on("message", (raw: Buffer) => {
      try {
        const msg = JSON.parse(raw.toString())

        // Client sends { action: "subscribe", symbol: "SNI" }
        if (msg.action === "subscribe" && msg.symbol) {
          client.watchlist.add(msg.symbol)
          app.log.info(`Account ${accountId} subscribed to ${msg.symbol}`)
        }

        // Client sends { action: "unsubscribe", symbol: "SNI" }
        if (msg.action === "unsubscribe" && msg.symbol) {
          client.watchlist.delete(msg.symbol)
        }
      } catch {
        // Ignore malformed messages
      }
    })

    socket.on("close", () => {
      wsGateway.removeClient(accountId, client)
      app.log.info(`WebSocket client disconnected: account=${accountId}`)
    })

    socket.on("error", (err: Error) => {
      app.log.error(`WebSocket error for account ${accountId}: ${err.message}`)
      wsGateway.removeClient(accountId, client)
    })
  })
}