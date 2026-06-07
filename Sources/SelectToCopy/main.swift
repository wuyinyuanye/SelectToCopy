import Cocoa

let app = NSApplication.shared

if let bundleIdentifier = Bundle.main.bundleIdentifier {
    let currentPID = ProcessInfo.processInfo.processIdentifier
    let alreadyRunning = NSRunningApplication
        .runningApplications(withBundleIdentifier: bundleIdentifier)
        .contains { $0.processIdentifier != currentPID }

    if alreadyRunning {
        app.terminate(nil)
    }
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
