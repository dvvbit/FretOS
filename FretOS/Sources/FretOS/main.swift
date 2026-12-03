import Foundation
import FretOSCore

if CommandLine.arguments.contains("--probe") {
    // Dev aid (mirrors xplorer.py --debug): print what the guitar sends, send no keys.
    let device = GuitarDevice()
    var last: Set<GuitarInput>? = nil
    device.onConnectionChange = { print($0 ? "connected" : "disconnected") }
    device.onReport = { r in
        if r.buttons != last {
            last = r.buttons
            let names = GuitarInput.allCases.filter(r.buttons.contains).map(\.rawValue)
            print(names, "whammy=\(r.whammy) tilt=\(r.tilt)")
        }
    }
    setvbuf(stdout, nil, _IOLBF, 0)
    print("Probing for guitar… (Ctrl+C to quit)")
    device.start()
    dispatchMain()
} else if CommandLine.arguments.contains("--timing") {
    // Calibration: record 20 s of fast strumming and fret changes, report the real timing.
    let device = GuitarDevice()
    let lock = NSLock()
    var analyzer = TimingAnalyzer(tuning: SettingsStore().settings.tuning)
    setvbuf(stdout, nil, _IOLBF, 0)
    device.onConnectionChange = { connected in
        guard connected else { print("disconnected"); return }
        print("Guitar found. Strum as FAST as you can (mostly down) and switch frets, for 20 seconds…")
        DispatchQueue.global().asyncAfter(deadline: .now() + 20) {
            device.stop()
            lock.lock(); print("\n" + analyzer.summary); lock.unlock()
            exit(0)
        }
    }
    device.onReport = { r in
        let t = ProcessInfo.processInfo.systemUptime
        lock.lock(); analyzer.add(r, at: t); lock.unlock()
    }
    print("Looking for the guitar… (quit the FretOS app first, it holds the guitar)")
    device.start()
    dispatchMain()
} else if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
    MainActor.assumeIsolated { Snapshot.run(to: CommandLine.arguments[i + 1]) }
} else {
    FretOSApp.main()
}
