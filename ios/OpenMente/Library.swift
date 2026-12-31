#if DEBUG && targetEnvironment(simulator) && LOCAL_CHANNEL
import SwiftUI
import WebKit

struct Library: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        guard let url = Bundle.main.url(forResource: "Reader", withExtension: "html"),
              let html = try? String(contentsOf: url, encoding: .utf8) else {
            view.loadHTMLString("Reader unavailable. Rebuild the simulator app.", baseURL: nil)
            return view
        }
        view.loadHTMLString(html.replacingOccurrences(of: "__LOCAL_SOURCE__", with: data.base64EncodedString()), baseURL: nil)
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
    func makeCoordinator() -> Delegate { Delegate() }
    final class Delegate: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
            decisionHandler(action.request.url?.absoluteString == "about:blank" ? .allow : .cancel)
        }
    }
}
#endif
