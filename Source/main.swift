import AppKit
signal(SIGPIPE, SIG_IGN)
let app = NSApplication.shared
let companion = Companion()
app.setActivationPolicy(.accessory)
app.delegate = companion
app.run()
