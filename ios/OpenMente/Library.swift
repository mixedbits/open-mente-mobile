#if DEBUG && ((targetEnvironment(simulator) && LOCAL_CHANNEL) || USB_CHANNEL)
import SwiftUI
import WebKit

struct Library: UIViewRepresentable {
    let data: Data
    var onReady: (() -> Void)? = nil

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        guard let url = Bundle.main.url(forResource: "Reader", withExtension: "html"),
              let html = try? String(contentsOf: url, encoding: .utf8) else {
            view.loadHTMLString("Reader unavailable. Rebuild the debug app.", baseURL: nil)
            return view
        }
        view.loadHTMLString(html.replacingOccurrences(of: "__LOCAL_SOURCE__", with: data.base64EncodedString()), baseURL: nil)
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
    func makeCoordinator() -> Delegate { Delegate(onReady) }
    final class Delegate: NSObject, WKNavigationDelegate {
        private let onReady: (() -> Void)?
        init(_ ready: (() -> Void)?) { onReady = ready }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard let onReady else { return }
            Task { @MainActor [weak webView] in
                for _ in 0..<30 {
                    guard let webView else { return }
                    let check = "document.querySelector('h1')?.textContent === 'My classes' && !!document.querySelector('.summary')"
                    if (try? await webView.evaluateJavaScript(check)) as? Bool == true {
                        onReady()
                        return
                    }
                    try? await Task.sleep(for: .milliseconds(100))
                }
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
            decisionHandler(action.request.url?.absoluteString == "about:blank" ? .allow : .cancel)
        }
    }
}
#endif
