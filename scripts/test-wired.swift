@main
struct WiredSessionTest {
    static func main() {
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
