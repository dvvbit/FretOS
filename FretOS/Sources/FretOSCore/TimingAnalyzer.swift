import Foundation

/// Calibration aid: feed it every raw report with its arrival time, then read `summary`.
/// Measures how the guitar actually behaves when strummed fast, and counts the strums and
/// fret changes the current debounce settings would mishandle.
public struct TimingAnalyzer {
    public let tuning: Tuning

    public private(set) var reports = 0
    public private(set) var strums = 0
    /// Time from a strum switch releasing to the next press of the same switch (ms).
    public private(set) var strumGapsMs: [Double] = []
    /// How long each strum press stayed down (ms).
    public private(set) var strumHoldsMs: [Double] = []
    /// Strums the strum debounce would merge into the previous one (gap shorter than it).
    public private(set) var swallowedStrums = 0
    /// Strums that landed while a just-lifted fret was still held by its debounce.
    public private(set) var staleFretStrums = 0
    /// Time between consecutive reports (ms): how often the guitar talks.
    public private(set) var reportIntervalsMs: [Double] = []

    private var lastTime: TimeInterval?
    private var buttons: Set<GuitarInput> = []
    private var pressedAt: [GuitarInput: TimeInterval] = [:]
    private var releasedAt: [GuitarInput: TimeInterval] = [:]

    private static let frets: [GuitarInput] = [.green, .red, .yellow, .blue, .orange]

    public init(tuning: Tuning) { self.tuning = tuning }

    public mutating func add(_ report: RawGuitarReport, at t: TimeInterval) {
        reports += 1
        if let lastTime { reportIntervalsMs.append((t - lastTime) * 1000) }
        lastTime = t
        let now = report.buttons
        for input in GuitarInput.allCases {
            let was = buttons.contains(input), isDown = now.contains(input)
            if isDown && !was { pressed(input, at: t, frets: now) }
            if !isDown && was { released(input, at: t) }
        }
        buttons = now
    }

    private mutating func pressed(_ input: GuitarInput, at t: TimeInterval, frets held: Set<GuitarInput>) {
        pressedAt[input] = t
        guard input.isStrum else { return }
        strums += 1
        if let r = releasedAt[input] {
            let gap = (t - r) * 1000
            strumGapsMs.append(gap)
            if gap < Double(tuning.strumDebounceMs) { swallowedStrums += 1 }
        }
        let fretWindow = Double(tuning.otherDebounceMs) / 1000
        if Self.frets.contains(where: { f in
            !held.contains(f) && releasedAt[f].map { t - $0 < fretWindow } == true
        }) { staleFretStrums += 1 }
    }

    private mutating func released(_ input: GuitarInput, at t: TimeInterval) {
        releasedAt[input] = t
        if input.isStrum, let p = pressedAt[input] { strumHoldsMs.append((t - p) * 1000) }
    }

    public var summary: String {
        func stats(_ xs: [Double]) -> String {
            guard !xs.isEmpty else { return "none" }
            let s = xs.sorted()
            let pct = { (q: Double) in s[min(s.count - 1, Int(Double(s.count - 1) * q))] }
            return String(format: "min %.1f  median %.1f  p90 %.1f  max %.1f ms", s[0], pct(0.5), pct(0.9), s.last!)
        }
        var lines = [
            "Reports: \(reports)   report interval: \(stats(reportIntervalsMs))",
            "Strums: \(strums)",
            "  gap between strums (release → next press): \(stats(strumGapsMs))",
            "  strum held down for:                       \(stats(strumHoldsMs))",
            "  strums the \(tuning.strumDebounceMs) ms strum debounce would SWALLOW: \(swallowedStrums)",
            "  strums within \(tuning.otherDebounceMs) ms of lifting a fret (FretOS now lifts the fret first): \(staleFretStrums)",
        ]
        if let shortest = strumGapsMs.min() {
            lines.append(String(format: "Shortest real gap between strums: %.1f ms", shortest))
        }
        return lines.joined(separator: "\n")
    }
}
