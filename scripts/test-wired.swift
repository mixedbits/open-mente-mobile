@main
struct WiredSessionTest {
    static func main() {
        // Advance the watchdog without ever completing the outstanding probe.
        var stalled = WiredSession()
        stalled.verify(0, at: .zero, connected: true)
        let pending = stalled.generation
        precondition(!stalled.expire(at: .seconds(59)))
        precondition(stalled.expire(at: .seconds(60)))
        precondition(!stalled.visible && pending != stalled.generation)
        stalled.verify(pending, at: .seconds(61), connected: true)
        precondition(!stalled.visible)
        var session = WiredSession()
        precondition(!session.visible)
        session.verify(0, at: .zero, connected: true)
        precondition(session.visible)
        session.hide()
        session.verify(0, at: .seconds(1), connected: true)
        precondition(!session.visible)
        session.verify(1, at: .seconds(59), connected: true)
        precondition(session.visible)
        session.hide()
        session.verify(2, at: .seconds(60), connected: false)
        precondition(!session.visible)
        session.verify(2, at: .seconds(119), connected: true)
        precondition(!session.visible)
    }
}
