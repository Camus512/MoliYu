import AppKit
signal(SIGPIPE, SIG_IGN)
let app = NSApplication.shared
if !CommandLine.arguments.contains("--self-test") {
    AppLanguage.current = .resolve(saved: UserDefaults.standard.string(forKey: AppLanguage.preference))
}
let companion = Companion()
app.setActivationPolicy(.accessory)
app.delegate = companion
app.run()
