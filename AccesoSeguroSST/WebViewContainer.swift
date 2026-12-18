import SwiftUI
import WebKit
import UIKit

struct WebViewContainer: UIViewRepresentable {
    @EnvironmentObject var appState: AppState

    func makeCoordinator() -> Coordinator {
        Coordinator(appState: appState)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "iOSBridge")
        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 15/255, green: 23/255, blue: 42/255, alpha: 1.0)
        webView.scrollView.backgroundColor = UIColor(red: 15/255, green: 23/255, blue: 42/255, alpha: 1.0)
        webView.allowsBackForwardNavigationGestures = true

        // User-Agent móvil compatible con Google Apps Script
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Mobile/15E148 Safari/604.1"

        context.coordinator.observeProgress(of: webView)

        if let url = URL(string: appState.scriptUrl), !appState.scriptUrl.isEmpty {
            context.coordinator.lastLoadedUrl = appState.scriptUrl
            context.coordinator.lastReloadToken = appState.reloadToken
            webView.load(URLRequest(url: url))
        }

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if let clearToken = appState.clearCacheToken, clearToken != context.coordinator.lastClearCacheToken {
            context.coordinator.lastClearCacheToken = clearToken
            let dataTypes = WKWebsiteDataStore.allWebsiteDataTypes()
            WKWebsiteDataStore.default().removeData(ofTypes: dataTypes, modifiedSince: .distantPast) {
                DispatchQueue.main.async {
                    if let url = URL(string: appState.scriptUrl), !appState.scriptUrl.isEmpty {
                        context.coordinator.lastLoadedUrl = appState.scriptUrl
                        context.coordinator.lastReloadToken = appState.reloadToken
                        webView.load(URLRequest(url: url))
                    }
                }
            }
            return
        }

        guard !appState.scriptUrl.isEmpty, let url = URL(string: appState.scriptUrl) else { return }

        if context.coordinator.lastLoadedUrl != appState.scriptUrl || context.coordinator.lastReloadToken != appState.reloadToken {
            context.coordinator.lastLoadedUrl = appState.scriptUrl
            context.coordinator.lastReloadToken = appState.reloadToken
            webView.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKDownloadDelegate {
        let appState: AppState
        var lastLoadedUrl: String = ""
        var lastReloadToken: UUID = UUID()
        var lastClearCacheToken: UUID? = nil
        private var progressObservation: NSKeyValueObservation?
        private var pendingDownloadUrl: URL?

        init(appState: AppState) {
            self.appState = appState
        }

        deinit {
            progressObservation?.invalidate()
        }

        func observeProgress(of webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    self?.appState.loadProgress = view.estimatedProgress
                    self?.appState.isLoading = view.estimatedProgress < 1.0
                }
            }
        }

        // MARK: - WKScriptMessageHandler (PDF & Excel desde JS)
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "iOSBridge",
                  let dict = message.body as? [String: Any],
                  let action = dict["action"] as? String,
                  action == "saveBase64File",
                  let base64 = dict["base64"] as? String,
                  let fileName = dict["fileName"] as? String else {
                return
            }

            guard let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters) else {
                appState.showToast("No se pudo decodificar el archivo")
                return
            }

            let tempDir = FileManager.default.temporaryDirectory
            let safeName = fileName.replacingOccurrences(of: "/", with: "_")
            let fileURL = tempDir.appendingPathComponent(safeName)

            do {
                try data.write(to: fileURL, options: .atomic)
                DispatchQueue.main.async {
                    self.presentShareSheet(for: fileURL)
                }
            } catch {
                appState.showToast("Error al guardar archivo: \(error.localizedDescription)")
            }
        }

        private func presentShareSheet(for fileURL: URL) {
            guard let rootVC = topViewController() else { return }
            let activityVC = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
            if let popover = activityVC.popoverPresentationController {
                popover.sourceView = rootVC.view
                popover.sourceRect = CGRect(x: rootVC.view.bounds.midX, y: rootVC.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }
            rootVC.present(activityVC, animated: true)
        }

        // MARK: - WKNavigationDelegate
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.appState.isLoading = true
                self.appState.pageHadError = false
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.appState.isLoading = false
                self.appState.loadProgress = 1.0
                self.appState.pageHadError = false
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleNavigationError(error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleNavigationError(error)
        }

        private func handleNavigationError(_ error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            DispatchQueue.main.async {
                self.appState.isLoading = false
                if !self.appState.isOnline
                    || nsError.code == NSURLErrorNotConnectedToInternet
                    || nsError.code == NSURLErrorTimedOut
                    || nsError.code == NSURLErrorCannotFindHost
                    || nsError.code == NSURLErrorCannotConnectToHost {
                    self.appState.pageHadError = true
                }
            }
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            let scheme = (url.scheme ?? "").lowercased()
            if ["mailto", "tel", "whatsapp"].contains(scheme) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }

            let host = (url.host ?? "").lowercased()
            // Mantener dominios de Google Apps Script dentro del WebView
            if host == "script.google.com"
                || host.hasSuffix(".googleusercontent.com")
                || host == "googleusercontent.com"
                || host == "accounts.google.com" {
                decisionHandler(.allow)
                return
            }

            // Abrir Drive, Sheets, YouTube y enlaces target="_blank" en apps nativas / Safari
            if navigationAction.targetFrame == nil
                || host.contains("drive.google.com")
                || host.contains("docs.google.com")
                || host.contains("youtube.com")
                || host.contains("youtu.be") {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }

            if navigationAction.shouldPerformDownload {
                decisionHandler(.download)
                return
            }

            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
            download.delegate = self
        }

        // MARK: - WKDownloadDelegate
        func download(_ download: WKDownload,
                      decideDestinationUsing response: URLResponse,
                      suggestedFilename: String,
                      completionHandler: @escaping (URL?) -> Void) {
            let safeName = suggestedFilename.replacingOccurrences(of: "/", with: "_")
            let dest = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
            try? FileManager.default.removeItem(at: dest)
            pendingDownloadUrl = dest
            completionHandler(dest)
        }

        func downloadDidFinish(_ download: WKDownload) {
            if let fileURL = pendingDownloadUrl {
                DispatchQueue.main.async {
                    self.presentShareSheet(for: fileURL)
                }
            }
        }

        // MARK: - WKUIDelegate (Cámara QR en vivo, target="_blank", Alert/Confirm)
        func webView(_ webView: WKWebView,
                     requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo,
                     type: WKMediaCaptureType,
                     decisionHandler: @escaping (WKPermissionDecision) -> Void) {
            decisionHandler(.grant)
        }

        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                UIApplication.shared.open(url)
            }
            return nil
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping () -> Void) {
            guard let rootVC = topViewController() else {
                completionHandler()
                return
            }
            let alert = UIAlertController(title: "AccesoSeguro SST", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in completionHandler() })
            rootVC.present(alert, animated: true)
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (Bool) -> Void) {
            guard let rootVC = topViewController() else {
                completionHandler(false)
                return
            }
            let alert = UIAlertController(title: "Confirmar", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in completionHandler(true) })
            rootVC.present(alert, animated: true)
        }

        private func topViewController() -> UIViewController? {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
                return nil
            }
            var top = root
            while let presented = top.presentedViewController {
                top = presented
            }
            return top
        }
    }
}
