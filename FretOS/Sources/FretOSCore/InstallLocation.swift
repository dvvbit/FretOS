/// macOS "App Translocation": a downloaded app opened straight from Downloads (or the unzipped
/// folder) runs from a hidden read-only copy. If the original is then moved or deleted,
/// the app crashes. Detecting it lets us ask the user to move FretOS to Applications.
public enum InstallLocation {
    public static func isTranslocated(bundlePath: String) -> Bool {
        bundlePath.contains("/AppTranslocation/")
    }
}
