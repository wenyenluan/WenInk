import AppKit
import InputMethodKit

let bundle = Bundle.main
let folder = bundle.resourcePath!
#if TESTING
if CommandLine.arguments.contains("--test") {
    runTests(folder)
    exit(0)
}
#endif
let app = NSApplication.shared
guard let server = IMKServer(name: bundle.object(forInfoDictionaryKey: "InputMethodConnectionName") as? String,
                             bundleIdentifier: bundle.bundleIdentifier!) else { exit(1) }
if CommandLine.arguments.contains("--smoke-test") {
    guard NSClassFromString("WenInkController") is IMKInputController.Type else { exit(2) }
    print("PASS • IMKServer initialized and controller class resolved")
    exit(0)
}
withExtendedLifetime(server) { app.run() }
