import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Minimal WebSocket abstraction used by `RelayTransport`.
///
/// The transport depends only on this protocol (no concrete socket type), so a Windows/NIO backend
/// can be dropped in later without touching transport logic. Frames are opaque `Data`.
public protocol WebSocketClient: Sendable {
    /// A stream of inbound message payloads; finishes when the socket closes or errors.
    var incoming: AsyncStream<Data> { get }
    /// Opens the connection and starts delivering `incoming`.
    func connect() async throws
    /// Sends one message.
    func send(_ data: Data) async throws
    /// Closes the connection and finishes `incoming`.
    func close() async
}

/// Apple/Foundation backend backed by `URLSessionWebSocketTask`. (Foundation is cross-platform; a
/// dedicated NIO backend can replace this on Windows, where URLSession WebSockets may be absent.)
public final class URLSessionWebSocketClient: WebSocketClient, @unchecked Sendable {
    private let task: URLSessionWebSocketTask
    private let incomingStream: AsyncStream<Data>
    private let incomingContinuation: AsyncStream<Data>.Continuation

    public var incoming: AsyncStream<Data> { incomingStream }

    public init(url: URL, session: URLSession = .shared) {
        self.task = session.webSocketTask(with: url)
        (incomingStream, incomingContinuation) = AsyncStream<Data>.makeStream()
    }

    public func connect() async throws {
        task.resume()
        startReceiveLoop()
    }

    private func startReceiveLoop() {
        Task { [task, incomingContinuation] in
            while true {
                do {
                    switch try await task.receive() {
                    case let .data(data):
                        incomingContinuation.yield(data)
                    case let .string(text):
                        incomingContinuation.yield(Data(text.utf8))
                    @unknown default:
                        break
                    }
                } catch {
                    incomingContinuation.finish()
                    return
                }
            }
        }
    }

    public func send(_ data: Data) async throws {
        try await task.send(.data(data))
    }

    public func close() async {
        task.cancel(with: .normalClosure, reason: nil)
        incomingContinuation.finish()
    }
}
