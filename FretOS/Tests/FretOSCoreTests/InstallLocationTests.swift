import XCTest
@testable import FretOSCore

final class InstallLocationTests: XCTestCase {
    func testTranslocatedPathIsDetected() {
        XCTAssertTrue(InstallLocation.isTranslocated(bundlePath:
            "/private/var/folders/ab/xyz/T/AppTranslocation/1234-ABCD/d/FretOS.app"))
    }
    func testApplicationsPathIsNotTranslocated() {
        XCTAssertFalse(InstallLocation.isTranslocated(bundlePath: "/Applications/FretOS.app"))
    }
}
