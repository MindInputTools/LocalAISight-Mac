import SwiftUI
import WebKit

/// Renders a Markdown string as HTML inside a WKWebView.
/// Uses Apple's AttributedString for simple cases, falls back to bundled JS (marked.js via CDN) for full GFM.
struct MarkdownView: NSViewRepresentable {
    let markdown: String

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        // Transparent background to blend with the window
        webView.setValue(false, forKey: "drawsBackground")
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        let html = buildHTML(from: markdown)
        webView.loadHTMLString(html, baseURL: nil)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    class Coordinator: NSObject, WKNavigationDelegate {
        // Open external links in the default browser
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }
    }

    // MARK: - HTML generation

    private func buildHTML(from markdown: String) -> String {
        // Use the marked.js CDN for full CommonMark + GFM support.
        // The script is loaded from CDN; if offline, we fall back gracefully.
        let escapedMarkdown = markdown
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "`", with: "\\`")

        // Detect system color scheme
        return """
        <!doctype html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="color-scheme" content="light dark">
          <style>
            :root {
              color-scheme: light dark;
            }
            body {
              font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
              font-size: 14px;
              line-height: 1.6;
              padding: 16px 20px;
              margin: 0;
              word-wrap: break-word;
              color: light-dark(#1c1c1e, #f5f5f7);
              background: transparent;
            }
            h1 { font-size: 1.6em; margin-top: 0.8em; }
            h2 { font-size: 1.3em; margin-top: 1.2em; }
            h3 { font-size: 1.1em; margin-top: 1em; }
            pre {
              background: light-dark(#f5f5f7, #2c2c2e);
              border-radius: 8px;
              padding: 12px;
              overflow-x: auto;
              font-size: 13px;
            }
            code {
              font-family: "SF Mono", Menlo, Monaco, monospace;
              background: light-dark(#f0f0f2, #3a3a3c);
              border-radius: 4px;
              padding: 1px 5px;
              font-size: 0.9em;
            }
            pre code { background: none; padding: 0; }
            table { border-collapse: collapse; width: 100%; margin: 1em 0; }
            th, td { border: 1px solid light-dark(#d1d1d6, #48484a); padding: 6px 10px; text-align: left; }
            th { background: light-dark(#f2f2f7, #2c2c2e); }
            blockquote {
              border-left: 4px solid light-dark(#c7c7cc, #48484a);
              margin: 0;
              padding: 8px 16px;
              color: light-dark(#6e6e73, #98989d);
            }
            a { color: light-dark(#007aff, #0a84ff); }
            img { max-width: 100%; }
            ul, ol { padding-left: 1.5em; }
            li { margin: 0.2em 0; }
          </style>
          <script src="https://cdn.jsdelivr.net/npm/marked/marked.min.js"></script>
        </head>
        <body>
          <div id="content">Loading...</div>
          <script>
            const md = `\(escapedMarkdown)`;
            if (typeof marked !== 'undefined') {
              document.getElementById('content').innerHTML = marked.parse(md, { breaks: true, gfm: true });
            } else {
              // Fallback: plain text if CDN fails
              document.getElementById('content').innerText = md;
            }
          </script>
        </body>
        </html>
        """
    }
}
