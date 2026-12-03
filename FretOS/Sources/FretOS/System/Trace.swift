import Foundation

/// Diagnostic recording, on only when launched with `--trace`.
/// Writes ~/Library/Logs/FretOS/trace-<time>.csv: every guitar report and every key posted,
/// with timestamps in ms, so timing problems can be measured instead of guessed.
final class Trace: @unchecked Sendable {
    static let shared = Trace()
    let enabled = CommandLine.arguments.contains("--trace")

    private let lock = NSLock()
    private var lines: [String] = []
    private var file: FileHandle?
    private var timer: DispatchSourceTimer?

    private init() {
        guard enabled else { return }
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/FretOS")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss"
        let url = dir.appendingPathComponent("trace-\(f.string(from: Date())).csv")
        FileManager.default.createFile(atPath: url.path, contents: Data("kind,t_ms,a,b,c\n".utf8))
        file = try? FileHandle(forWritingTo: url)
        file?.seekToEndOfFile()
        NSLog("FretOS: tracing to %@", url.path)
        let t = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        t.schedule(deadline: .now() + 1, repeating: 1)
        t.setEventHandler { [weak self] in self?.flush() }
        t.resume()
        timer = t
    }

    static var nowMs: Double { ProcessInfo.processInfo.systemUptime * 1000 }

    /// R: a report. a = buttons bitmask, b = ms spent waiting in the USB read,
    /// c = ms between the previous read returning and this read starting (time not listening).
    func report(buttons: Int, waitMs: Double, idleMs: Double) {
        add(String(format: "R,%.3f,%d,%.3f,%.3f", Self.nowMs, buttons, waitMs, idleMs))
    }

    /// K: a key posted. a = key code, b = 1 down / 0 up.
    func key(_ code: UInt16, down: Bool) {
        add(String(format: "K,%.3f,%d,%d,", Self.nowMs, code, down ? 1 : 0))
    }

    private func add(_ line: String) {
        guard enabled else { return }
        lock.lock(); lines.append(line); lock.unlock()
    }

    private func flush() {
        lock.lock(); let out = lines; lines.removeAll(keepingCapacity: true); lock.unlock()
        guard !out.isEmpty else { return }
        file?.write(Data((out.joined(separator: "\n") + "\n").utf8))
    }
}
