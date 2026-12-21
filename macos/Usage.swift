import AppKit
import WebKit
import CoreFoundation

enum UsageState: Equatable {
    case loading, signedOut, unavailable
    case free(Int64, Int64, Date), freePercent(Double, Int64, Date), pro(Int64?)
}
struct UsageParser {
    static func count(_ raw: Any?) -> Int64? {
        guard let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
        let value = n.decimalValue
        guard value >= 0, value <= Decimal(Int64.max), value == Decimal(n.int64Value) else { return nil }
        return n.int64Value
    }
    static func parse(_ object: Any?) -> UsageState {
        guard let obj = object as? [String: Any], let state = obj["state"] as? String else { return .unavailable }
        if state == "signedOut" { return .signedOut }
        guard state == "ready", let u = obj["usage"] as? [String: Any],
              let plan = u["plan"] as? String else { return .unavailable }
        let rawUsed = u["callsUsed"], included = u["callsIncluded"]
        let hasUsed = rawUsed != nil && !(rawUsed is NSNull)
        let used = count(rawUsed)
        if hasUsed && used == nil { return .unavailable }
        var reset: Date?
        if let rawReset = u["resetsAt"], !(rawReset is NSNull) {
            guard let value = rawReset as? String else { return .unavailable }
            let f = ISO8601DateFormatter()
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            guard let date = f.date(from: value) ?? ISO8601DateFormatter().date(from: value) else { return .unavailable }
            reset = date
        }
        if plan == "pro", included == nil || included is NSNull, !hasUsed || included != nil { return .pro(used) }
        if plan == "free", let date = reset {
            if let exact = used, let limit = count(included), limit > 0 { return .free(exact, limit, date) }
            if !hasUsed, let n = u["pct"] as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
               n.doubleValue.isFinite, n.doubleValue >= 0, n.doubleValue <= 100 {
                let limit = included == nil || included is NSNull ? 10000 : count(included)
                if let limit = limit, limit > 0 { return .freePercent(n.doubleValue, limit, date) }
            }
        }
        return .unavailable
    }
    static func dashboard(_ url: URL?) -> Bool {
        guard let u = url else { return false }
        return u.scheme == "https" && u.host?.lowercased() == "mcp.desktopcommander.app" &&
            (u.port == nil || u.port == 443) && u.user == nil && u.password == nil
    }
}
final class Account: NSObject, WKNavigationDelegate, WKUIDelegate {
    static let page = URL(string: "https://mcp.desktopcommander.app/usage")!
    let web: WKWebView
    let window: NSWindow
    var popups: [NSWindow] = []
    var changed: ((UsageState) -> Void)?
    var started = false, fetching = false, ready = false, navigating = false
    var request = UUID()
    override init() {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .default()
        web = WKWebView(frame: .zero, configuration: c)
        window = NSWindow(contentRect: NSRect(x: 0,y: 0,width: 950,height: 680),
                          styleMask: [.titled,.closable,.miniaturizable,.resizable], backing: .buffered, defer: false)
        super.init()
        window.title = "Desktop Commander account"
        window.isReleasedWhenClosed = false
        window.contentView = web
        web.navigationDelegate = self; web.uiDelegate = self
    }
    func show() { if !started { refresh() }; window.center(); window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true) }
    func refresh() {
        guard !fetching, !navigating else { return }
        if !started { started = true; web.load(URLRequest(url: Self.page)); return }
        guard ready else { web.load(URLRequest(url: Self.page)); return }
        guard UsageParser.dashboard(web.url) else { changed?(.signedOut); return }
        fetching = true
        let id = UUID()
        request = id
        let js = """
        const controller = new AbortController();
        const timer = setTimeout(() => controller.abort(), 10000);
        try {
          const opts = {credentials:'include', cache:'no-store',redirect:'error',signal:controller.signal};
          const session = await fetch('/auth/session',opts);
          if (!session.ok) return {state:'unavailable'};
          if ((await session.json()).authenticated !== true) return {state:'signedOut'};
          const response = await fetch('https://auth.desktopcommander.app/auth/billing/usage',opts);
          if (response.status === 401) return {state:'signedOut'};
          if (!response.ok) return {state:'unavailable'};
          const data = await response.json();
          const u = data.usage;
          if (!u || typeof u !== 'object') return {state:'unavailable'};
          const usage = {};
          for (const k of ['plan','callsUsed','callsIncluded','pct','resetsAt']) if (Object.prototype.hasOwnProperty.call(u,k)) usage[k]=u[k];
          return {state:'ready', usage};
        } catch(e) { return {state:'unavailable'}; }
        finally { clearTimeout(timer); }
        """
        web.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { [weak self] result in
            guard let self = self, self.request == id else { return }
            self.fetching = false
            guard UsageParser.dashboard(self.web.url) else { self.changed?(.signedOut); return }
            switch result { case .success(let value): self.changed?(UsageParser.parse(value))
            case .failure: self.changed?(.unavailable) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            guard let self = self, self.request == id, self.fetching else { return }
            self.request = UUID(); self.fetching = false; self.changed?(.unavailable)
        }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === web else { return }
        ready = true; navigating = false
        window.title = "Desktop Commander account · " + (web.url?.host ?? "")
        if UsageParser.dashboard(web.url) { refresh() }
        else if web.url?.host == "auth.desktopcommander.app" { changed?(.signedOut) }
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if webView === web { ready = false; navigating = true; fetching = false; request = UUID() }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { if webView === web { ready = false; navigating = false; changed?(.unavailable) } }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { if webView === web { ready = false; navigating = false; changed?(.unavailable) } }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let u = navigationAction.request.url
        decisionHandler(u?.scheme == "https" && u?.user == nil && u?.password == nil || u?.absoluteString == "about:blank" ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard window.isVisible, navigationAction.request.url?.scheme == "https" || navigationAction.request.url?.absoluteString == "about:blank" else { return nil }
        let v = WKWebView(frame: .zero, configuration: configuration)
        v.navigationDelegate = self; v.uiDelegate = self
        let w = NSWindow(contentRect: NSRect(x:0,y:0,width:680,height:700),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        w.title = "Desktop Commander sign-in"; w.isReleasedWhenClosed = false
        w.contentView = v; popups.append(w); w.center(); w.makeKeyAndOrderFront(nil)
        return v
    }
    func webViewDidClose(_ webView: WKWebView) {
        if let i = popups.firstIndex(where: {$0.contentView === webView}) {
            popups.remove(at: i).close()
            web.reload()
        }
    }
}
