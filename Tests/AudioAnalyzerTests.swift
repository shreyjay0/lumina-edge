import Cocoa

// Exercise the production FFT, main queue, delay, and reconnect timer without
// recording the runner's system audio or requiring a privacy dialog.
private final class TestSource: AudioSource {
    var fail = false
    var stopped = false
    private var send: (() -> Void)?

    func start(on queue: DispatchQueue, receive: @escaping ([Float], Double) -> Void) throws {
        if fail { throw NSError(domain: "TestOutput", code: 1) }
        let samples = (0..<AudioWindow.size).map { Float(sin(Double($0) * .pi / 256)) }
        send = { queue.sync { receive(samples, 48000) } }
    }

    func pulse() { send?() }
    func stop() { stopped = true }
}

@main
struct AudioAnalyzerTests {
    static func wait(until condition: () -> Bool, timeout: Double = 5) {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            precondition(Date() < deadline, "Timed out waiting for analyzer")
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
    }

    @MainActor static func main() {
        _ = NSApplication.shared
        let state = VisualizerState()
        var taps = [TestSource]()
        var failures = 0
        let analyzer = AudioAnalyzer(state: state) {
            let tap = TestSource()
            if failures > 0 {
                tap.fail = true
                failures -= 1
            }
            taps.append(tap)
            return tap
        }
        state.visualDelay = 150
        analyzer.beginSession(.dj)
        let start = ProcessInfo.processInfo.systemUptime
        taps[0].pulse()
        wait { state.active }
        precondition(ProcessInfo.processInfo.systemUptime - start >= 0.145)
        precondition(state.bassLevel > 0 && state.frequencyData.contains { $0 > 0 })

        // In-flight light frames from the old output must never revive the show.
        state.visualDelay = 500
        taps[0].pulse()
        failures = 1
        analyzer.outputChanged()
        analyzer.outputChanged()
        wait { taps.count >= 3 }
        precondition(taps.count == 3 && taps[0].stopped && taps[1].stopped)
        precondition(state.playing == .dj && !state.active && state.bassLevel == 0)
        state.visualDelay = 0
        taps[2].pulse()
        wait { state.active }
        precondition(state.bassLevel > 0 && state.playing == .dj)

        var errors = 0
        analyzer.onSessionFailure = { _ in errors += 1 }
        failures = 4
        analyzer.outputChanged()
        wait { errors > 0 }
        precondition(taps.count == 6 && errors == 1 && state.playing == nil)
        failures = 0
        analyzer.start()
        analyzer.outputChanged()
        analyzer.stop()
        RunLoop.main.run(until: Date().addingTimeInterval(0.55))
        precondition(taps.count == 7 && taps.allSatisfy { $0.stopped })
        print("FFT, visual delay, route debounce, bounded retries, session recovery and cancellation passed")
    }
}
