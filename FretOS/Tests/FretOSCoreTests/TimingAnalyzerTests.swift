import XCTest
@testable import FretOSCore

final class TimingAnalyzerTests: XCTestCase {
    func rep(_ b: Set<GuitarInput>) -> RawGuitarReport { RawGuitarReport(buttons: b) }

    func testCountsStrumGapsAndSwallowedStrums() {
        var a = TimingAnalyzer(tuning: Tuning())   // 10 ms strum debounce
        a.add(rep([.strumDown]), at: 0.000)
        a.add(rep([]), at: 0.030)
        a.add(rep([.strumDown]), at: 0.036)          // 6 ms gap: would be swallowed
        a.add(rep([]), at: 0.070)
        a.add(rep([.strumDown]), at: 0.120)          // 50 ms gap: fine
        XCTAssertEqual(a.strums, 3)
        XCTAssertEqual(a.strumGapsMs.map { $0.rounded() }, [6, 50])
        XCTAssertEqual(a.strumHoldsMs.map { $0.rounded() }, [30, 34])
        XCTAssertEqual(a.swallowedStrums, 1)
    }

    func testStrumRightAfterLiftingAFretIsStale() {
        var a = TimingAnalyzer(tuning: Tuning())   // 8 ms fret debounce
        a.add(rep([.red]), at: 0.000)
        a.add(rep([.green]), at: 0.100)              // red lifted at 100 ms
        a.add(rep([.green, .strumDown]), at: 0.104)  // strum 4 ms later: red still held
        a.add(rep([.yellow]), at: 0.200)
        a.add(rep([.yellow, .strumDown]), at: 0.220) // 20 ms after lifting green: fine
        XCTAssertEqual(a.strums, 2)
        XCTAssertEqual(a.staleFretStrums, 1)
    }
}
