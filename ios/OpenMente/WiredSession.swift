#if DEBUG && (USB_SESSION_TEST || (USB_CHANNEL && !targetEnvironment(simulator)))
// Only the current foreground interval may authorize revealing the web view.
struct WiredSession {
    private(set) var generation = 0
    private(set) var visible = false
    private var lastCheck: Duration?

    mutating func hide() {
        generation += 1
        visible = false
    }

    func expired(at now: Duration) -> Bool {
        guard let lastCheck else { return false }
        return now - lastCheck >= .seconds(60)
    }

    mutating func verify(_ probe: Int, at now: Duration, connected: Bool) {
        guard generation == probe else { return }
        visible = connected && !expired(at: now)
        if visible { lastCheck = now }
    }
}
#endif
