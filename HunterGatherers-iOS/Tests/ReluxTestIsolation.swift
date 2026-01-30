import Foundation
import Relux

actor ReluxTestIsolation {
    static let shared = ReluxTestIsolation()

    private var isLocked = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    private func lock() async {
        guard !isLocked else {
            await withCheckedContinuation { continuation in
                waiters.append(continuation)
            }
            return
        }
        isLocked = true
    }

    private func unlock() {
        if waiters.isEmpty {
            isLocked = false
            return
        }
        let continuation = waiters.removeFirst()
        continuation.resume()
    }

    func withExclusiveRelux<T>(_ body: () async throws -> T) async rethrows -> T {
        await lock()
        defer { unlock() }

        await MainActor.run { Relux.shared = nil }
        do {
            let result = try await body()
            await MainActor.run { Relux.shared = nil }
            return result
        } catch {
            await MainActor.run { Relux.shared = nil }
            throw error
        }
    }
}
