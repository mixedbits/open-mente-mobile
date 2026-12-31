#if DEBUG && (USB_SESSION_TEST || (USB_CHANNEL && !targetEnvironment(simulator)))
// Only the current foreground interval may authorize revealing the web view.
struct WiredSession {
    private(set) var generation = 0
    private(set) var visible = false
    private(set) var deadline: Duration?

    mutating func hide() {
        generation += 1
        visible = false
    }

    func expired(at now: Duration) -> Bool {
        guard let deadline else { return false }
        return now >= deadline
    }

    mutating func expire(at now: Duration) -> Bool {
        guard expired(at: now) else { return false }
        hide()
        return true
    }

    mutating func verify(_ probe: Int, at now: Duration, connected: Bool) {
        guard generation == probe else { return }
        visible = connected && !expired(at: now)
        if visible { deadline = now + .seconds(60) }
    }
}
#endif
