import Foundation
import Darwin

actor StdIOCaptureService {
    static let shared = StdIOCaptureService()

    private enum Config {
        static let maxCaptureBytes = 2_000_000
        static let ioBufferSize = 8_192
    }

    private var captureURL: URL?
    private var isCapturing: Bool = false

    private var originalStdoutFD: Int32?
    private var originalStderrFD: Int32?
    private var pipeReadFD: Int32?
    private var captureFileFD: Int32?
    private var pumpTask: Task<Void, Never>?

    func startNewMatchCapture() async {
        guard !isCapturing else { return }

        do {
            let directory = try exportDirectory()
            let url = directory.appendingPathComponent("action-log-full-stdout-stderr-\(timestamp()).log")
            let fd = try openCaptureFile(at: url)

            let originalOut = dup(STDOUT_FILENO)
            let originalErr = dup(STDERR_FILENO)
            guard originalOut >= 0, originalErr >= 0 else {
                close(fd)
                if originalOut >= 0 { close(originalOut) }
                if originalErr >= 0 { close(originalErr) }
                return
            }

            var fds: [Int32] = [0, 0]
            guard pipe(&fds) == 0 else {
                close(fd)
                close(originalOut)
                close(originalErr)
                return
            }

            let readFD = fds[0]
            let writeFD = fds[1]

            dup2(writeFD, STDOUT_FILENO)
            dup2(writeFD, STDERR_FILENO)
            close(writeFD)

            setvbuf(stdout, nil, _IONBF, 0)
            setvbuf(stderr, nil, _IONBF, 0)

            captureURL = url
            isCapturing = true
            originalStdoutFD = originalOut
            originalStderrFD = originalErr
            pipeReadFD = readFD
            captureFileFD = fd

            pumpTask?.cancel()
            pumpTask = Self.makePumpTask(
                readFD: readFD,
                teeFD: originalOut,
                captureFD: fd,
                maxCaptureBytes: Config.maxCaptureBytes,
                bufferSize: Config.ioBufferSize
            )
        } catch {
            return
        }
    }

    func stopCapture() async {
        guard isCapturing else { return }
        isCapturing = false

        // Point stdio back at the originals first: that releases the pipe's write ends,
        // so the pump sees EOF and exits.
        if let originalOut = originalStdoutFD {
            dup2(originalOut, STDOUT_FILENO)
        }
        if let originalErr = originalStderrFD {
            dup2(originalErr, STDERR_FILENO)
        }

        if let task = pumpTask {
            pumpTask = nil
            _ = await task.result
        }

        // Close descriptors only after the pump has exited — it reads and tees until EOF.
        if let originalOut = originalStdoutFD {
            close(originalOut)
            originalStdoutFD = nil
        }
        if let originalErr = originalStderrFD {
            close(originalErr)
            originalStderrFD = nil
        }
        if let readFD = pipeReadFD {
            close(readFD)
            pipeReadFD = nil
        }
        if let fd = captureFileFD {
            close(fd)
            captureFileFD = nil
        }
    }

    func makeExportCopy() async throws -> URL {
        guard let sourceURL = captureURL else {
            throw ExportError.noCaptureAvailable
        }

        if let fd = captureFileFD {
            fsync(fd)
        }

        let directory = try exportDirectory()
        let destinationURL = directory.appendingPathComponent("action-log-full-stdout-stderr-export-\(timestamp()).log")
        try? FileManager.default.removeItem(at: destinationURL)
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        return destinationURL
    }

    /// The pump must never run on this actor's executor: the loop has no suspension points
    /// and `Darwin.read` blocks, so an actor-isolated pump would monopolize the actor —
    /// `stopCapture`/`makeExportCopy` could never run and teardown would deadlock.
    /// It owns no actor state; the descriptors stay open until `stopCapture` joins it.
    private static func makePumpTask(
        readFD: Int32,
        teeFD: Int32,
        captureFD: Int32,
        maxCaptureBytes: Int,
        bufferSize: Int
    ) -> Task<Void, Never> {
        Task.detached(priority: .utility) {
            var buffer = [UInt8](repeating: 0, count: bufferSize)
            var bytesWritten = 0
            var didHitSizeLimit = false

            while true {
                let bytesRead: Int = buffer.withUnsafeMutableBytes { rawBuffer in
                    guard let baseAddress = rawBuffer.baseAddress else { return 0 }
                    return Darwin.read(readFD, baseAddress, rawBuffer.count)
                }

                guard bytesRead > 0 else { break }

                buffer.withUnsafeBytes { rawBuffer in
                    guard let baseAddress = rawBuffer.baseAddress else { return }
                    _ = Darwin.write(teeFD, baseAddress, bytesRead)

                    guard !didHitSizeLimit else { return }
                    let remaining = max(0, maxCaptureBytes - bytesWritten)
                    guard remaining > 0 else {
                        didHitSizeLimit = true
                        return
                    }
                    let toWrite = min(bytesRead, remaining)
                    _ = Darwin.write(captureFD, baseAddress, toWrite)
                    bytesWritten += toWrite
                    if toWrite < bytesRead {
                        didHitSizeLimit = true
                    }
                }
            }
        }
    }

    private func exportDirectory() throws -> URL {
        let base = try FileManager.default.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let directory = base.appendingPathComponent("ActionLogExports", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func openCaptureFile(at url: URL) throws -> Int32 {
        let path = url.path
        let fd = open(path, O_CREAT | O_WRONLY | O_TRUNC, S_IRUSR | S_IWUSR | S_IRGRP | S_IROTH)
        guard fd >= 0 else { throw ExportError.failedToCreateCaptureFile }
        return fd
    }

    private func timestamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }

    enum ExportError: Error {
        case noCaptureAvailable
        case failedToCreateCaptureFile
    }
}
