import Foundation
import Hummingbird
import HummingbirdWebSocket
import RelayProtocol

/// Serializes RelayDownstream messages to the WebSocket as binary frames.
actor FrameWriter {
    private let outbound: WebSocketOutboundWriter
    init(outbound: WebSocketOutboundWriter) { self.outbound = outbound }

    func send(_ message: RelayDownstream) async {
        guard let data = try? RelayCoding.encode(message) else { return }
        try? await outbound.write(.binary(ByteBuffer(bytes: data)))
    }
}

@main
struct TundraRelayServer {
    static func main() async throws {
        let port = Int(ProcessInfo.processInfo.environment["PORT"] ?? "8080") ?? 8080
        let registry = RoomRegistry()

        let router = Router()
        router.get("health") { _, _ in "OK" }

        let wsRouter = Router(context: BasicWebSocketRequestContext.self)
        wsRouter.ws("ws") { inbound, outbound, context in
            let query = context.request.uri.queryParameters
            let room = query.get("room").map { String($0) } ?? "default"
            let client = query.get("client").map { String($0) } ?? UUID().uuidString
            let peer = RelayPeerID(client)
            let relayRoom = await registry.room(for: room)
            let writer = FrameWriter(outbound: outbound)

            await relayRoom.join(peer: peer) { downstream in
                await writer.send(downstream)
            }

            do {
                for try await message in inbound.messages(maxSize: 1 << 20) {
                    guard case let .binary(buffer) = message else { continue }
                    let data = Data(buffer: buffer)
                    guard case let .data(frame)? = try? RelayCoding.decode(RelayUpstream.self, from: data) else { continue }
                    await relayRoom.route(from: peer, frame: frame)
                }
            } catch {
                // fall through to cleanup on any inbound error
            }

            await relayRoom.leave(peer: peer)
            await registry.dropIfEmpty(room)
        }

        let app = Application(
            router: router,
            server: .http1WebSocketUpgrade(webSocketRouter: wsRouter),
            configuration: .init(address: .hostname("0.0.0.0", port: port))
        )
        try await app.runService()
    }
}
