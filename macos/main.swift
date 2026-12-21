import AppKit
import Foundation

private let title = "Commander Companion"
private let appVersion = "1.1.1"
private let releaseURL = URL(string: "https://github.com/ZeroFlagLabs/commander-companion/releases/latest")!
private let manifestURL = URL(string: "https://raw.githubusercontent.com/ZeroFlagLabs/commander-companion/main/updates/latest.json")!
private let ink = NSColor(red: 30/255, green: 38/255, blue: 51/255, alpha: 1)
private let blue = NSColor(red: 0, green: 120/255, blue: 215/255, alpha: 1)
private let muted = NSColor(red: 102/255, green: 111/255, blue: 125/255, alpha: 1)
private func label(_ text: String, _ size: CGFloat = 13, _ weight: NSFont.Weight = .regular, _ colour: NSColor = ink) -> NSTextField {
    let l = NSTextField(labelWithString: text)
    l.font = .systemFont(ofSize: size, weight: weight); l.textColor = colour
    l.lineBreakMode = .byTruncatingTail
    return l
}
private func place(_ v: NSView, in parent: NSView, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    v.frame = NSRect(x: x,y: y,width: w,height: h); parent.addSubview(v)
}
private func card() -> NSView {
    let v = NSView(); v.wantsLayer = true; v.layer?.backgroundColor = NSColor.white.cgColor
    v.layer?.cornerRadius = 10; v.layer?.borderWidth = 1
    v.layer?.borderColor = NSColor(red: 221/255, green: 226/255, blue: 234/255, alpha: 1).cgColor
    return v
}
// Consistent optical layout for the small custom-drawn areas, using native fonts.
private func rgb(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat) -> NSColor {
    NSColor(red:r/255,green:g/255,blue:b/255,alpha:1)
}
private func line(_ string:String, size:CGFloat, weight:NSFont.Weight = .regular, colour:NSColor = ink) -> NSAttributedString {
    NSAttributedString(string:string,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:colour])
}
private func drawLine(_ text:NSAttributedString, x:CGFloat, centreY:CGFloat, rightAligned:Bool = false) {
    let measured = text.size()
    text.draw(at:NSPoint(x:rightAligned ? x-measured.width : x,y:centreY-measured.height/2))
}
private func filledRound(_ rect:NSRect,_ radius:CGFloat,_ colour:NSColor) {
    colour.setFill(); NSBezierPath(roundedRect:rect,xRadius:radius,yRadius:radius).fill()
}
private final class StatusLine:NSView {
    var caption = "Checking status…"
    var symbol = "clock"
    var colour = rgb(139,93,13)
    func update(_ text:String,_ icon:String,_ tint:NSColor) {
        caption=text; symbol=icon; colour=tint
        setAccessibilityLabel(text); needsDisplay=true
    }
    override func draw(_ dirtyRect:NSRect) {
        super.draw(dirtyRect)
        let t = line(caption,size:20,weight:.semibold,colour:colour)
        let cy = bounds.midY
        let diameter:CGFloat=18, gap:CGFloat=9
        let left = (bounds.width - diameter - gap - t.size().width)/2
        colour.setStroke()
        let circle=NSBezierPath(ovalIn:NSRect(x:left,y:cy-diameter/2,width:diameter,height:diameter))
        circle.lineWidth=1.7; circle.stroke()
        let path=NSBezierPath(); path.lineWidth=1.7; path.lineCapStyle = .round; path.lineJoinStyle = .round
        if symbol == "checkmark.circle" {
            path.move(to:NSPoint(x:left+4.5,y:cy))
            path.line(to:NSPoint(x:left+8,y:cy-3.7))
            path.line(to:NSPoint(x:left+13.5,y:cy+4))
        } else if symbol == "minus.circle" {
            path.move(to:NSPoint(x:left+4.5,y:cy)); path.line(to:NSPoint(x:left+13.5,y:cy))
        } else if symbol == "exclamationmark.circle" {
            path.move(to:NSPoint(x:left+9,y:cy+5)); path.line(to:NSPoint(x:left+9,y:cy-0.5))
            colour.setFill(); NSBezierPath(ovalIn:NSRect(x:left+8,y:cy-5,width:2,height:2)).fill()
        } else {
            path.move(to:NSPoint(x:left+9,y:cy+5)); path.line(to:NSPoint(x:left+9,y:cy)); path.line(to:NSPoint(x:left+13,y:cy-2))
        }
        path.stroke()
        drawLine(t,x:left+diameter+gap,centreY:cy)
    }
}
// Borderless, right-aligned text link; retains NSButton keyboard/action semantics.
private final class AccountLink:NSButton {
    var rightAligned=true
    var alwaysUnderline=false
    private var hovered=false
    private var track:NSTrackingArea?
    override func updateTrackingAreas() {
        if let t=track {removeTrackingArea(t)}
        let t=NSTrackingArea(rect:bounds,options:[.mouseEnteredAndExited,.activeAlways,.inVisibleRect],owner:self,userInfo:nil)
        addTrackingArea(t); track=t; super.updateTrackingAreas()
    }
    override func resetCursorRects() { if isEnabled {addCursorRect(bounds,cursor:.pointingHand)} }
    override func mouseEntered(with event:NSEvent) {hovered=true; needsDisplay=true}
    override func mouseExited(with event:NSEvent) {hovered=false; needsDisplay=true}
    override func draw(_ dirtyRect:NSRect) {
        let font=NSFont.systemFont(ofSize:11.5)
        let t=NSAttributedString(string:title,attributes:[.font:font,.foregroundColor:isEnabled ? blue : muted,.underlineStyle:(hovered || alwaysUnderline) ? NSUnderlineStyle.single.rawValue : 0])
        drawLine(t,x:rightAligned ? bounds.maxX : bounds.minX,centreY:bounds.midY,rightAligned:rightAligned)
        if window?.firstResponder === self {
            NSColor.keyboardFocusIndicatorColor.setStroke()
            let path=NSBezierPath(roundedRect:bounds.insetBy(dx:1,dy:1),xRadius:2,yRadius:2); path.lineWidth=1; path.stroke()
        }
    }
}
private final class RefreshControl:NSButton {
    override func resetCursorRects() { if isEnabled {addCursorRect(bounds,cursor:.pointingHand)} }
    override func draw(_ dirtyRect:NSRect) {
        let cx=bounds.midX,cy=bounds.midY,r:CGFloat=5.3
        let tint=isEnabled ? blue : muted
        tint.setStroke()
        let p=NSBezierPath(); p.lineWidth=1.3; p.lineCapStyle = .round
        p.appendArc(withCenter:NSPoint(x:cx,y:cy),radius:r,startAngle:45,endAngle:325,clockwise:false); p.stroke()
        tint.setFill()
        let a=NSBezierPath(); a.move(to:NSPoint(x:cx+r*0.707,y:cy+r*0.707+1))
        a.line(to:NSPoint(x:cx+r*0.707+1.5,y:cy+r*0.707-3))
        a.line(to:NSPoint(x:cx+r*0.707-2.5,y:cy+r*0.707-1.5)); a.close(); a.fill()
        if window?.firstResponder === self {
            NSColor.keyboardFocusIndicatorColor.setStroke()
            let path=NSBezierPath(roundedRect:bounds.insetBy(dx:1,dy:1),xRadius:3,yRadius:3); path.lineWidth=1; path.stroke()
        }
    }
}
private final class UsagePanel:NSView {
    var state:UsageState = .loading {didSet {needsDisplay=true}}
    var stamp:Date?
    private let pad:CGFloat=16
    private func number(_ n:Int64)->String {
        let f=NumberFormatter(); f.numberStyle = .decimal; f.locale=Locale(identifier:"en_GB")
        return f.string(from:NSNumber(value:n)) ?? String(n)
    }
    override func draw(_ dirtyRect:NSRect) {
        super.draw(dirtyRect)
        let right=bounds.width-pad
        let known:Bool
        let pro:Bool
        switch state {case .free,.freePercent: known=true; pro=false; case .pro: known=true; pro=true; default: known=false; pro=false}
        drawLine(line("Tool calls this month",size:11.5,colour:muted),x:pad,centreY:89)
        if known {
            let badge=NSRect(x:right-46,y:79,width:46,height:20)
            filledRound(badge,7,pro ? rgb(235,230,255) : rgb(230,242,255))
            let t=line(pro ? "PRO" : "FREE",size:10.5,weight:.semibold,colour:pro ? rgb(104,68,184) : rgb(0,101,181))
            drawLine(t,x:badge.midX-t.size().width/2,centreY:badge.midY)
            if let stamp=stamp {
                let df=DateFormatter(); df.dateFormat="HH:mm"
                drawLine(line("Updated "+df.string(from:stamp),size:10.5,colour:muted),x:right-82,centreY:89,rightAligned:true)
            }
        }
        func bottom(_ text:String) {drawLine(line(text,size:11.5,colour:muted),x:pad,centreY:16)}
        switch state {
        case let .pro(used):
            drawLine(line("Unlimited",size:27,weight:.bold),x:pad,centreY:57)
            drawLine(line("No monthly tool-call limit",size:11.5,colour:rgb(31,117,80)),x:pad,centreY:34)
            bottom(used.map { number($0)+" calls this month" } ?? "Call count not provided")
        case .free,.freePercent:
            let limit: Int64, reset: Date, fraction: Double, exact: Bool, prominent: String
            switch state {
            case let .free(used, cap, date): limit=cap; reset=date; fraction=Double(used)/Double(cap); exact=true; prominent=number(used)
            case let .freePercent(pct, cap, date): limit=cap; reset=date; fraction=pct/100; exact=false; prominent=String(format:"%.2f",pct).replacingOccurrences(of:#"\.?0+$"#,with:"",options:.regularExpression)+"%"
            default: return
            }
            let n=line(prominent,size:27,weight:.bold)
            let cap=line(exact ? "/ "+number(limit) : "of "+number(limit)+" calls",size:11.5,colour:muted)
            let available=right-pad-7
            // Adapt only in exceptional large-count cases; keep both values within the card.
            let width=n.size().width+cap.size().width
            let display=n.size().width+cap.size().width>available ? line(prominent,size: max(15,27*available/width),weight:.bold) : n
            let baseline:CGFloat=46
            let largeFont=display.attribute(.font,at:0,effectiveRange:nil) as! NSFont
            let capFont=cap.attribute(.font,at:0,effectiveRange:nil) as! NSFont
            display.draw(at:NSPoint(x:pad,y:baseline+largeFont.descender))
            cap.draw(at:NSPoint(x:pad+display.size().width+8,y:baseline+capFont.descender))
            let track=NSRect(x:pad,y:31,width:bounds.width-2*pad,height:5)
            filledRound(track,2.5,rgb(234,238,244))
            if fraction>0 {
                let w=max(5,track.width*min(fraction,1))
                filledRound(NSRect(x:track.minX,y:track.minY,width:w,height:5),2.5,fraction>=1 ? rgb(191,58,49) : fraction>=0.8 ? rgb(194,125,20) : blue)
            }
            let df=DateFormatter(); df.locale=Locale(identifier:"en_GB"); df.timeZone=TimeZone(secondsFromGMT:0); df.dateFormat="d MMM"
            bottom((fraction>=1 ? "Allowance reached" : exact ? "\(Int(floor(fraction*100)))% used" : "Usage percentage")+" · Resets "+df.string(from:reset))
        case .loading,.signedOut,.unavailable:
            let loading=state == .loading, signed=state == .signedOut
            drawLine(line(loading ? "Checking usage…" : signed ? "Sign in to see usage" : "Usage unavailable",size:21,weight:.semibold,colour:loading || signed ? ink : muted),x:pad,centreY:56)
            drawLine(line(loading ? "Connecting to your account." : signed ? "Sign in to your Desktop Commander account." : "Try again, or view your account online.",size:11.5,colour:muted),x:pad,centreY:34)
            bottom("Your connection is unaffected.")
        }
    }
}
private func parseVersion(_ s: String) -> [Int]? {
    let raw = s.hasPrefix("v") ? String(s.dropFirst()) : s
    let a = raw.split(separator: ".",omittingEmptySubsequences: false)
    guard a.count == 3, a.allSatisfy({!$0.isEmpty && $0.allSatisfy({$0.isASCII && $0.isNumber})}), a.compactMap({Int($0)}).count == 3 else {return nil}
    return a.compactMap {Int($0)}
}

private final class ControlProbe:NSObject {
    var links=0, refreshes=0
    @objc func link(_ sender:Any?) {links += 1}
    @objc func refresh(_ sender:Any?) {refreshes += 1}
}
final class Companion: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let window = NSWindow(contentRect:NSRect(x:0,y:0,width:480,height:414),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
    private let statusCard = StatusLine()
    let detail = label("Checking for an existing Desktop Commander Remote session.",13,.regular,muted)
    let foot = label("Checking Desktop Commander Remote.",11.5,.regular,muted)
    private let usagePanel = UsagePanel()
    let connectButton = NSButton(title:"Connect",target:nil,action:nil)
    let terminalButton = NSButton(title:"Open terminal",target:nil,action:nil)
    private let refreshButton = RefreshControl(frame:.zero)
    private let accountButton = AccountLink(frame:.zero)
    let startBox = NSButton(checkboxWithTitle:"Start with macOS",target:nil,action:nil)
    let account = Account()
    let terminalWindow = NSWindow(contentRect:NSRect(x:0,y:0,width:760,height:480),styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
    let output = NSTextView()
    let input = NSTextField()
    var statusItem: NSStatusItem!
    var menuStatus: NSMenuItem!
    var menuConnection: NSMenuItem!
    var records: [AgentRecord] = []
    var owned = false, busy = false, valid = false, startingUntil: Date?
    var usage: UsageState = .loading
    var lastUsage = Date.distantPast
    var timer: Timer?
    var lastLog = ""
    var about: NSWindow?
    var updateStatus: NSTextField?
    var updatePref: NSButton?
    var aboutCheckButton: NSButton?
    var licenceWindow: NSWindow?
    var updateMessage = "Not checked"
    var updateChecking = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        window.title = title
        window.isReleasedWhenClosed = false; window.delegate = self
        window.appearance = NSAppearance(named: .aqua)
        let root = NSView(frame:NSRect(x:0,y:0,width:480,height:414))
        root.wantsLayer = true; root.layer?.backgroundColor = NSColor(red:247/255,green:248/255,blue:250/255,alpha:1).cgColor
        window.contentView = root
        let art = NSImageView()
        if let url = Bundle.main.url(forResource:"Commander",withExtension:"png") { art.image = NSImage(contentsOf:url) }
        art.imageScaling = .scaleProportionallyUpOrDown
        place(art,in:root,26,343,47,53)
        place(label(title,19,.semibold),in:root,86,366,336,26)
        place(label("Connect this Mac via Desktop Commander Remote",12,.regular,muted),in:root,86,342,350,20)
        let aboutImage=NSImage(systemSymbolName:"info.circle",accessibilityDescription:"About and updates")
        let aboutButton=NSButton(title:"ⓘ",target:self,action:#selector(showAbout))
        if let image=aboutImage { aboutButton.image=image.withSymbolConfiguration(.init(pointSize:17,weight:.regular)) ?? image; aboutButton.imagePosition = .imageOnly }
        aboutButton.isBordered=false; aboutButton.contentTintColor=muted
        aboutButton.toolTip="About and updates"
        place(aboutButton,in:root,426,364,28,28)
        place(statusCard,in:root,20,276,440,39)
        renderStatus("Checking status…",symbol:"clock",colour:NSColor(red:139/255,green:93/255,blue:13/255,alpha:1))
        detail.alignment = .center; detail.maximumNumberOfLines = 2; detail.lineBreakMode = .byWordWrapping
        place(detail,in:root,26,226,428,42)
        for (button,action,x) in [(connectButton,#selector(toggleConnection),26.0),(terminalButton,#selector(showTerminal),173.0),(NSButton(title:"Minimise",target:self,action:#selector(minimise)),#selector(minimise),320.0)] {
            button.target = self; button.action = action; button.bezelStyle = .rounded; button.controlSize = .large
            place(button,in:root,x,172,134,43)
        }
        let usageCard = card(); place(usageCard,in:root,26,52,428,108)
        place(usagePanel,in:usageCard,0,0,428,108)
        refreshButton.target=self; refreshButton.action = #selector(forceRefresh)
        refreshButton.isBordered=false; refreshButton.setButtonType(.momentaryChange)
        refreshButton.toolTip="Refresh usage now"; refreshButton.setAccessibilityLabel("Refresh usage")
        place(refreshButton,in:usageCard,336,77,24,24)
        accountButton.target=self; accountButton.action = #selector(openAccount)
        accountButton.isBordered=false; accountButton.setButtonType(.momentaryChange)
        accountButton.title="View usage"; accountButton.setAccessibilityRole(.link)
        place(accountButton,in:usageCard,310,5,102,22)
        startBox.target=self; startBox.action = #selector(changeStartup); startBox.state = AgentControl.startup ? .on : .off
        startBox.font = .systemFont(ofSize:11.5,weight:.regular)
        startBox.sizeToFit()
        let boxWidth=ceil(startBox.frame.width), boxHeight=ceil(startBox.frame.height)
        place(startBox,in:root,454-boxWidth,26-boxHeight/2,boxWidth,boxHeight)
        // Native checkbox and footer label share the title's actual baseline.
        foot.sizeToFit()
        let textHeight=ceil(foot.frame.height)
        let checkTitle=(startBox.cell as? NSButtonCell)?.titleRect(forBounds:startBox.bounds) ?? startBox.bounds
        let titleCentre=startBox.frame.minY+checkTitle.midY
        place(foot,in:root,26,titleCentre-textHeight/2-2, max(0,startBox.frame.minX-26-10),textHeight)
        account.changed = { [weak self] state in self?.renderUsage(state) }
        statusItem = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        statusItem.button?.title = "CC ○"
        statusItem.button?.toolTip = title
        let menu = NSMenu()
        menuStatus = NSMenuItem(title:"Checking status…",action:nil,keyEquivalent:""); menu.addItem(menuStatus)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title:"Show Commander Companion",action:#selector(showMain),keyEquivalent:""))
        menuConnection = NSMenuItem(title:"Connect",action:#selector(toggleConnection),keyEquivalent:""); menu.addItem(menuConnection)
        menu.addItem(NSMenuItem(title:"Open terminal",action:#selector(showTerminal),keyEquivalent:""))
        menu.addItem(NSMenuItem(title:"About and updates",action:#selector(showAbout),keyEquivalent:""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title:"Quit Commander Companion",action:#selector(quit),keyEquivalent:"q"))
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        setupTerminal()
        window.center()
        if CommandLine.arguments.contains("--control-test") {
            showMain()
            let probe=ControlProbe()
            refreshButton.target=probe; refreshButton.action=#selector(ControlProbe.refresh(_:))
            accountButton.target=probe; accountButton.action=#selector(ControlProbe.link(_:))
            renderUsage(.free(3340,10000,Date(timeIntervalSince1970:1798761600)))
            accountButton.performClick(nil); refreshButton.performClick(nil)
            guard accountButton.title == "View usage", probe.links == 1, probe.refreshes == 1 else {print("Known-state action failed"); exit(2)}
            renderUsage(.signedOut)
            accountButton.performClick(nil)
            guard accountButton.title == "Sign in", probe.links == 2 else {print("Signed-out action failed"); exit(3)}
            print("View usage, Sign in and Refresh native action dispatch: PASS")
            exit(0)
        }
        if CommandLine.arguments.contains("--window-test") {
            showMain()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                self.minimise()
                DispatchQueue.main.asyncAfter(deadline:.now()+1.0) {
                    guard self.window.isMiniaturized else {print("Minimise failed"); exit(2)}
                    _ = self.applicationShouldHandleReopen(NSApp,hasVisibleWindows:false)
                    DispatchQueue.main.asyncAfter(deadline:.now()+1.0) {
                        guard self.window.isVisible && !self.window.isMiniaturized else {print("Reopen failed"); exit(3)}
                        self.window.orderOut(nil)
                        _ = self.applicationShouldHandleReopen(NSApp,hasVisibleWindows:false)
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                            guard self.window.isVisible else {print("Reopen after close failed"); exit(4)}
                            print("Minimise, Dock reopen delegate and hidden-window reopen: PASS"); exit(0)
                        }
                    }
                }
            }
            return
        }
        if CommandLine.arguments.contains("--visual-test") {
            let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Caches/ZeroFlagLabs/CommanderCompanionPreview/Visual")
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                refreshStatus()
                let cases: [(String, UsageState)] = [("Pro", .pro(nil)), ("ProLegacy", .pro(18420)), ("FreePercent", .freePercent(33.4,10000,Date(timeIntervalSince1970:1798761600))), ("Free", .free(3340,10000,Date(timeIntervalSince1970:1798761600))), ("NearLimit", .free(8500,10000,Date(timeIntervalSince1970:1798761600))), ("AtLimit", .free(10000,10000,Date(timeIntervalSince1970:1798761600))), ("SignedOut", .signedOut), ("Unavailable", .unavailable)]
                for (name, state) in cases {
                    renderUsage(state)
                    guard let rep = root.bitmapImageRepForCachingDisplay(in:root.bounds) else {throw AgentControl.error("Cannot render view")}
                    root.cacheDisplay(in:root.bounds,to:rep)
                    guard let data = rep.representation(using:.png,properties:[:]) else {throw AgentControl.error("Cannot encode view")}
                    try data.write(to:folder.appendingPathComponent(name+".png"))
                }
                showAbout()
                DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                    do {
                        guard let content=self.about?.contentView,
                              let rep=content.bitmapImageRepForCachingDisplay(in:content.bounds) else {throw AgentControl.error("Cannot render About view")}
                        self.about?.displayIfNeeded()
                        content.cacheDisplay(in:content.bounds,to:rep)
                        guard let data=rep.representation(using:.png,properties:[:]) else {throw AgentControl.error("Cannot encode About view")}
                        try data.write(to:folder.appendingPathComponent("About.png"))
                        let buttons=content.subviews.compactMap{$0 as? NSButton}.filter{["Check for updates","Open GitHub release","Close"].contains($0.title)}
                        guard buttons.count==3,buttons.allSatisfy({$0.frame.height==43 && $0.frame.width==($0.title=="Close" ? 104 : 176) && $0.controlSize == .large}),
                              let close=buttons.first(where:{$0.title=="Close"}),abs(close.frame.midX-content.bounds.midX)<0.01 else {throw AgentControl.error("About button geometry mismatch")}
                        self.showLicence()
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                            do {
                                guard let content=self.licenceWindow?.contentView, let rep=content.bitmapImageRepForCachingDisplay(in:content.bounds) else {throw AgentControl.error("Cannot render licences")}
                                self.licenceWindow?.displayIfNeeded()
                                content.cacheDisplay(in:content.bounds,to:rep)
                                guard let data=rep.representation(using:.png,properties:[:]) else {throw AgentControl.error("Cannot encode licences")}
                                try data.write(to:folder.appendingPathComponent("Licences.png"))
                                print("Eight actual AppKit fixture views, About and Licences rendered; button geometry verified.")
                                exit(0)
                            } catch {print(error.localizedDescription); exit(2)}
                        }
                    } catch {print(error.localizedDescription); exit(2)}
                }
                return
            } catch {print(error.localizedDescription); exit(2)}
        }
        if CommandLine.arguments.contains("--check-usage") {
            account.changed = { state in
                switch state {
                case .free,.freePercent: print("Usage: Free")
                case .pro: print("Usage: Pro")
                case .signedOut: print("Usage: Signed out")
                case .unavailable: print("Usage: Unavailable")
                case .loading: print("Usage: Loading")
                }
                exit(state == .unavailable ? 2 : 0)
            }
            account.refresh()
            DispatchQueue.main.asyncAfter(deadline:.now()+25) {print("Usage: timed out"); exit(3)}
            return
        }
        if !CommandLine.arguments.contains("--minimised") { showMain() }
        refreshStatus()
        refreshUsage(force:true)
        if UserDefaults.standard.object(forKey:"CheckUpdates") as? Bool ?? true { checkUpdate() }
        timer = Timer.scheduledTimer(withTimeInterval:3,repeats:true) { [weak self] _ in
            guard let s = self else { return }
            s.refreshStatus()
            if s.window.isVisible && !s.window.isMiniaturized {
                let delay: Double
                switch s.usage {case .free,.freePercent,.pro: delay = 300; default: delay = 60}
                if Date().timeIntervalSince(s.lastUsage) >= delay { s.refreshUsage(force:false) }
            }
            if s.terminalWindow.isVisible { s.refreshTerminal() }
        }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {false}
    @objc func showMain() { window.deminiaturize(nil); window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true) }
    @objc func minimise() { window.miniaturize(nil) }
    func applicationShouldHandleReopen(_ sender:NSApplication, hasVisibleWindows flag:Bool) -> Bool {
        showMain()
        return false
    }
    private func renderStatus(_ caption:String,symbol:String,colour:NSColor) {
        statusCard.update(caption,symbol,colour)
    }
    @objc func quit() { NSApp.terminate(nil) }
    func windowShouldClose(_ sender:NSWindow) -> Bool { sender.orderOut(nil); return false }
    func alert(_ text:String) { let a = NSAlert(); a.messageText = title; a.informativeText = text; a.runModal() }
    func refreshStatus() {
        guard !busy else { return }
        do {
            records = try AgentControl.agents(); owned = AgentControl.loaded(); valid = true
            let running = !records.isEmpty
            if running { startingUntil = nil }
            let starting = !running && (startingUntil.map {$0 > Date()} ?? false)
            let caption = running ? "Running on this Mac" : starting ? "Starting…" : "Not running on this Mac"
            let colour = running ? NSColor(red:27/255,green:120/255,blue:66/255,alpha:1) : starting ? NSColor(red:139/255,green:93/255,blue:13/255,alpha:1) : NSColor(red:179/255,green:38/255,blue:30/255,alpha:1)
            renderStatus(caption,symbol:running ? "checkmark.circle" : starting ? "clock" : "minus.circle",colour:colour)
            detail.stringValue = running ? "Desktop Commander Remote is active." : starting ? "Open the terminal for setup progress or sign-in." : "Connect to start Desktop Commander Remote."
            foot.stringValue = running ? "Closing keeps the remote agent running." : starting ? "Desktop Commander Remote is starting." : "Desktop Commander Remote is stopped."
            connectButton.title = running || starting ? "Disconnect" : "Connect"
            connectButton.attributedTitle=NSAttributedString(string:connectButton.title,attributes:[.font:connectButton.font ?? NSFont.systemFont(ofSize:13),.foregroundColor:running ? rgb(179,38,30) : NSColor.controlTextColor])
            connectButton.isEnabled = true; terminalButton.isEnabled = running || starting || owned
            menuConnection.title = connectButton.title; menuConnection.isEnabled = true
            menuStatus.title = caption; statusItem.button?.title = running ? "CC ●" : "CC ○"
        } catch {
            valid = false; renderStatus("Unable to check status",symbol:"exclamationmark.circle",colour:NSColor(red:179/255,green:38/255,blue:30/255,alpha:1)); detail.stringValue = "The agent is unchanged."
            connectButton.isEnabled = false; menuConnection.isEnabled = false; menuStatus.title = statusCard.caption
        }
    }
    @objc func toggleConnection() {
        guard valid && !busy else {return}
        let observed = records
        let stopping = !observed.isEmpty || (startingUntil.map {$0 > Date()} ?? false)
        if stopping {
            let a = NSAlert(); a.messageText = "Disconnect this Mac?"
            a.informativeText = "ChatGPT will lose remote access to this Mac until you connect again. Your Windows PC is unaffected."
            a.addButton(withTitle:"Disconnect"); a.addButton(withTitle:"Cancel")
            guard a.runModal() == .alertFirstButtonReturn else {return}
        }
        busy = true; connectButton.isEnabled = false
        DispatchQueue.global(qos:.userInitiated).async {
            let err: Error?
            do { if stopping {try AgentControl.disconnect(observed)} else {try AgentControl.connect()}; err = nil }
            catch {err = error}
            DispatchQueue.main.async {
                self.busy = false; self.startingUntil = stopping || err != nil ? nil : Date().addingTimeInterval(90)
                self.refreshStatus()
                if let e = err {self.alert(e.localizedDescription)}
            }
        }
    }
    @objc func changeStartup() {
        do {try AgentControl.setStartup(startBox.state == .on)}
        catch {startBox.state = AgentControl.startup ? .on : .off; alert(error.localizedDescription)}
    }
    func refreshUsage(force:Bool) {lastUsage = Date(); refreshButton.isEnabled = false; account.refresh()
        DispatchQueue.main.asyncAfter(deadline:.now()+16) {[weak self] in self?.refreshButton.isEnabled = true}
    }
    @objc func forceRefresh() {refreshUsage(force:true)}
    @objc func openAccount() {
        if usage == .signedOut || usage == .loading || usage == .unavailable {account.show()}
        else {NSWorkspace.shared.open(Account.page)}
    }
    func renderUsage(_ state:UsageState) {
        usage=state; refreshButton.isEnabled=true
        usagePanel.stamp=Date(); usagePanel.state=state
        let summary:String
        switch state {
        case let .free(used,limit,reset): summary="Free. \(used) of \(limit) tool calls. Resets \(reset.formatted(date:.abbreviated,time:.omitted))."
        case let .freePercent(pct,limit,reset): summary="Free. \(pct) percent used of \(limit) calls. Resets \(reset.formatted(date:.abbreviated,time:.omitted))."
        case let .pro(used): summary="Pro. Unlimited. " + (used.map { "\($0) calls this month." } ?? "Call count not provided.")
        case .signedOut: summary="Sign in to see usage."
        case .loading: summary="Checking usage."
        case .unavailable: summary="Usage unavailable."
        }
        usagePanel.setAccessibilityElement(true)
        usagePanel.setAccessibilityRole(.staticText)
        usagePanel.setAccessibilityLabel("Tool calls this month. "+summary)
        accountButton.title=state == .signedOut ? "Sign in" : "View usage"
        accountButton.setAccessibilityLabel(accountButton.title); accountButton.needsDisplay=true
        let known:Bool
        switch state {case .free,.freePercent,.pro: known=true; default: known=false}
        refreshButton.frame.origin.x=known ? 336 : 388
        refreshButton.needsDisplay=true
    }
    func setupTerminal() {
        terminalWindow.title = "Desktop Commander terminal"; terminalWindow.isReleasedWhenClosed = false
        let view = NSView(frame:NSRect(x:0,y:0,width:760,height:480)); terminalWindow.contentView = view
        let scroll = NSScrollView(frame:NSRect(x:12,y:50,width:736,height:418)); scroll.autoresizingMask = [.width,.height]; scroll.hasVerticalScroller = true
        output.isEditable = false; output.isRichText = false; output.font = .monospacedSystemFont(ofSize:12,weight:.regular)
        output.backgroundColor = .black; output.textColor = .white; output.insertionPointColor = .white
        output.isVerticallyResizable = true; output.isHorizontallyResizable = false; output.autoresizingMask = [.width]
        output.textContainer?.widthTracksTextView = true; scroll.documentView = output; view.addSubview(scroll)
        input.placeholderString = "Enter a line of terminal input"; input.target = self; input.action = #selector(sendInput); input.autoresizingMask = [.width]
        place(input,in:view,12,12,650,27)
        let send = NSButton(title:"Send",target:self,action:#selector(sendInput)); send.autoresizingMask = [.minXMargin]; place(send,in:view,670,12,78,27)
    }
    @objc func showTerminal() {
        if !AgentControl.loaded() && !records.isEmpty {
            // macOS does not expose another process's console buffer.
            NSWorkspace.shared.openApplication(at:URL(fileURLWithPath:"/System/Applications/Utilities/Terminal.app"),configuration:NSWorkspace.OpenConfiguration(),completionHandler:nil)
            return
        }
        terminalWindow.center(); terminalWindow.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true); refreshTerminal()
    }
    func refreshTerminal() {
        let raw = AgentControl.tail()
        let text = raw.replacingOccurrences(of:"\u{001B}\\[[0-?]*[ -/]*[@-~]",with:"",options:.regularExpression).replacingOccurrences(of:"\r\n",with:"\n")
        guard text != lastLog else {return}
        let atEnd = output.enclosingScrollView.map { $0.contentView.bounds.maxY >= output.bounds.maxY-35 } ?? true
        lastLog = text; output.string = text
        if atEnd {output.scrollToEndOfDocument(nil)}
    }
    @objc func sendInput() {
        do {try AgentControl.send(input.stringValue); input.stringValue = ""}
        catch {alert(error.localizedDescription)}
    }
    @objc func showAbout() {
        if let w=about {w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true); return}
        let width:CGFloat=460, height:CGFloat=409, pad:CGFloat=24
        let w=NSWindow(contentRect:NSRect(x:0,y:0,width:width,height:height),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        w.title="About Commander Companion"; w.isReleasedWhenClosed=false; w.appearance=NSAppearance(named:.aqua)
        let v=NSView(frame:NSRect(x:0,y:0,width:width,height:height))
        v.wantsLayer=true; v.layer?.backgroundColor=rgb(247,248,250).cgColor; w.contentView=v
        let art=NSImageView()
        if let url=Bundle.main.url(forResource:"Commander",withExtension:"png") {art.image=NSImage(contentsOf:url)}
        art.imageScaling = .scaleProportionallyUpOrDown
        place(art,in:v,pad,329,56,56)
        place(label(title,20,.semibold),in:v,96,354,340,29)
        place(label("Version \(appVersion) · ZeroFlagLabs",12,.regular,muted),in:v,96,328,340,22)
        let desc=label("A macOS launcher and usage monitor for Desktop Commander Remote.",12)
        desc.maximumNumberOfLines=2; desc.lineBreakMode = .byWordWrapping
        place(desc,in:v,pad,281,412,25)
        let credits=label("Original application code: MIT Licence.\nThird-party components retain their own licences.\nNot affiliated with or endorsed by Desktop Commander.",12,.regular,muted)
        credits.maximumNumberOfLines=3; credits.lineBreakMode = .byWordWrapping
        place(credits,in:v,pad,216,412,54)
        let project=AccountLink(frame:.zero)
        project.title="Project on GitHub"; project.target=self; project.action=#selector(openProject)
        project.isBordered=false; project.rightAligned=false; project.alwaysUnderline=true
        project.setAccessibilityRole(.link); project.setAccessibilityLabel(project.title)
        place(project,in:v,pad,190,150,22)
        let licences=AccountLink(frame:.zero)
        licences.title="Licences"; licences.target=self; licences.action=#selector(showLicence)
        licences.isBordered=false; licences.alwaysUnderline=true
        licences.setAccessibilityRole(.link); licences.setAccessibilityLabel(licences.title)
        place(licences,in:v,336,190,100,22)
        let divider=NSView(); divider.wantsLayer=true; divider.layer?.backgroundColor=rgb(222,226,232).cgColor
        place(divider,in:v,pad,180,412,1)
        let c=NSButton(checkboxWithTitle:"Check for updates at launch",target:self,action:#selector(changeUpdates))
        c.font = .systemFont(ofSize:11.5,weight:.regular)
        c.state=(UserDefaults.standard.object(forKey:"CheckUpdates") as? Bool ?? true) ? .on : .off
        updatePref=c; place(c,in:v,pad,146,412,24)
        let l=label(updateMessage,12,.regular,muted); l.maximumNumberOfLines=2; l.lineBreakMode = .byWordWrapping
        l.setAccessibilityLabel("Update check status"); updateStatus=l; place(l,in:v,pad,96,412,32); layoutAboutStatus()
        // Same native bezel, control size and 43-point frame height as the locked main window.
        // Equal primary actions; a narrower centred Close button.
        let bw:CGFloat=176, closeWidth:CGFloat=104, bh:CGFloat=43, gap:CGFloat=14
        let left=(width-(2*bw+gap))/2
        for (name,action,x,y) in [
            ("Check for updates",#selector(checkUpdate),left,53.0),
            ("Open GitHub release",#selector(openRelease),left+bw+gap,53.0),
            ("Close",#selector(closeAbout),(width-closeWidth)/2,8.0)
        ] {
            let button=NSButton(title:name,target:self,action:action)
            button.bezelStyle = .rounded; button.controlSize = .large
            place(button,in:v,x,y,name == "Close" ? closeWidth : bw,bh)
            if name == "Check for updates" {aboutCheckButton=button; button.isEnabled = !updateChecking}
            if name == "Close" {button.keyEquivalent="\u{1b}"}
        }
        about=w
        let parent=window.frame
        if window.isVisible && !window.isMiniaturized {
            w.setFrameOrigin(NSPoint(x:parent.midX-w.frame.width/2,y:parent.midY-w.frame.height/2))
        } else {w.center()}
        w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true)
    }
    private func layoutAboutStatus() {
        guard let l=updateStatus else {return}
        let font=l.font ?? NSFont.systemFont(ofSize:12)
        let measured=(l.stringValue as NSString).boundingRect(with:NSSize(width:l.frame.width-4,height:100),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:font])
        l.frame.size.height=max(20,min(36,ceil(measured.height)+5))
    }
    @objc func closeAbout() {about?.orderOut(nil)}
    @objc func changeUpdates() {UserDefaults.standard.set(updatePref?.state == .on,forKey:"CheckUpdates")}
    @objc func openProject() {NSWorkspace.shared.open(URL(string:"https://github.com/ZeroFlagLabs/commander-companion")!)}
    @objc func openRelease() {NSWorkspace.shared.open(releaseURL)}
    @objc func showLicence() {
        if let w=licenceWindow {w.makeKeyAndOrderFront(nil); return}
        let w=NSWindow(contentRect:NSRect(x:0,y:0,width:620,height:450),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        w.title="Licences · Commander Companion"; w.isReleasedWhenClosed=false; w.appearance=NSAppearance(named:.aqua)
        w.minSize=NSSize(width:460,height:320)
        let v=NSView(frame:NSRect(x:0,y:0,width:620,height:450))
        v.wantsLayer=true; v.layer?.backgroundColor=rgb(247,248,250).cgColor; w.contentView=v
        let scroll=NSScrollView(frame:NSRect(x:16,y:65,width:588,height:369))
        scroll.hasVerticalScroller=true; scroll.autoresizingMask=[.width,.height]; scroll.borderType = .bezelBorder
        let t=NSTextView(frame:scroll.contentView.bounds)
        t.isEditable=false; t.isSelectable=true; t.isVerticallyResizable=true; t.isHorizontallyResizable=false
        t.autoresizingMask=[.width]; t.textContainer?.widthTracksTextView=true
        t.textContainerInset=NSSize(width:10,height:10)
        let licence=(Bundle.main.url(forResource:"LICENSE",withExtension:nil).flatMap{try? String(contentsOf:$0,encoding:.utf8)}) ?? "Licence unavailable."
        let body=NSMutableAttributedString()
        func section(_ heading:String,_ text:String) {
            body.append(line(heading+"\n",size:14,weight:.semibold))
            body.append(line(text+"\n\n",size:12,colour:ink))
        }
        section("Commander Companion · application licence",licence)
        section("Platform components","The macOS edition uses Apple AppKit and WebKit and the system Swift runtime. Desktop Commander Remote is independently supplied by its vendor. The macOS package does not bundle Microsoft WebView2.")
        t.textStorage?.setAttributedString(body); scroll.documentView=t; v.addSubview(scroll)
        let close=NSButton(title:"Close",target:self,action:#selector(closeLicence))
        close.bezelStyle = .rounded; close.controlSize = .large; close.keyEquivalent="\u{1b}"
        close.autoresizingMask=[.minXMargin,.maxXMargin]
        place(close,in:v,(620-134)/2,10,134,43)
        licenceWindow=w
        if let parent=about?.frame {w.setFrameOrigin(NSPoint(x:parent.midX-w.frame.width/2,y:parent.midY-w.frame.height/2))} else {w.center()}
        w.makeKeyAndOrderFront(nil)
        t.scrollRangeToVisible(NSRange(location:0,length:0))
    }
    @objc func closeLicence() {licenceWindow?.orderOut(nil)}
    @objc func checkUpdate() {
        guard !updateChecking else {return}
        updateChecking = true; aboutCheckButton?.isEnabled=false; updateMessage = "Checking for updates…"; updateStatus?.stringValue = updateMessage; layoutAboutStatus()
        var req = URLRequest(url:manifestURL); req.cachePolicy = .reloadIgnoringLocalCacheData; req.timeoutInterval = 12
        URLSession.shared.dataTask(with:req) {data,res,err in
            var message = "Unable to check for updates. Open the GitHub release."
            if err == nil, (res as? HTTPURLResponse)?.statusCode == 200,let d = data,let json = (try? JSONSerialization.jsonObject(with:d)) as? [String:Any],
                let tag = json["tag_name"] as? String,let latest = parseVersion(tag),json["draft"] as? Bool == false,json["prerelease"] as? Bool == false {
                message = (parseVersion(appVersion) ?? [1,1,1]).lexicographicallyPrecedes(latest) ? "Version \(tag) is available." : "You are up to date."
            }
            let result = message
            DispatchQueue.main.async {self.updateChecking = false; self.aboutCheckButton?.isEnabled=true; self.updateMessage = result; self.updateStatus?.stringValue = result; self.layoutAboutStatus()}
        }.resume()
    }
}

func selfTest() -> Int32 {
    var total = 0, failed = 0
    func check(_ name:String,_ passed:Bool) {total += 1; if !passed {failed += 1; print("FAIL: \(name)")}}
    let good = ["node /Users/test/.npm/_npx/abc/node_modules/.bin/desktop-commander remote","/usr/local/bin/node /tmp/node_modules/desktop-commander-mcp/dist/index.js remote"]
    for s in good {check("match",AgentControl.isRemote(s))}
    for s in ["npm exec @wonderwhy-er/desktop-commander@latest remote","node /tmp/desktop-commander remote --help","node /tmp/desktop-commander remote --logout","node /tmp/other remote","/bin/sh -c node /tmp/desktop-commander remote","node /tmp/desktop-commander"] {check("reject",!AgentControl.isRemote(s))}
    func parse(_ s:String)->UsageState {UsageParser.parse(try? JSONSerialization.jsonObject(with:Data(s.utf8)))}
    check("Pro",parse(#"{"state":"ready","usage":{"plan":"pro","callsUsed":1234,"callsIncluded":null}}"#) == .pro(1234))
    check("current Pro",parse(#"{"state":"ready","usage":{"plan":"pro","pct":null,"resetsAt":"2027-01-01T00:00:00.000Z","hasCallsThisMonth":true}}"#) == .pro(nil))
    let percentage = #"{"state":"ready","usage":{"plan":"free","pct":33.4,"resetsAt":"2027-01-01T00:00:00Z"}}"#
    if case .freePercent(33.4,10000,_) = parse(percentage) {check("percentage-only Free",true)} else {check("percentage-only Free",false)}
    for invalid in ["-1", "101", "true", "null", "\"33.4\""] {check("invalid percentage",parse(percentage.replacingOccurrences(of:"33.4",with:invalid)) == .unavailable)}
    for boundary in ["0","80","100"] {
        if case let .freePercent(pct,10000,_) = parse(percentage.replacingOccurrences(of:"33.4",with:boundary)) {check("percentage boundary",pct == Double(boundary))} else {check("percentage boundary",false)}
    }
    check("signed out",parse(#"{"state":"signedOut"}"#) == .signedOut)
    let free = parse(#"{"state":"ready","usage":{"plan":"free","callsUsed":999,"callsIncluded":1000,"resetsAt":"2027-01-01T00:00:00.000Z"}}"#)
    if case .free(999,1000,_) = free {check("Free",true)} else {check("Free",false)}
    for bad in [#"{"state":"ready","usage":{"plan":"unknown","callsUsed":0,"callsIncluded":null}}"#,
                #"{"state":"ready","usage":{"plan":"pro","callsUsed":true,"callsIncluded":null}}"#,
                #"{"state":"ready","usage":{"plan":"pro","callsUsed":1.2,"callsIncluded":null}}"#,
                #"{"state":"ready","usage":{"plan":"pro","callsUsed":-1,"callsIncluded":null}}"#,
                #"{"state":"ready","usage":{"plan":"free","callsUsed":0,"callsIncluded":0,"resetsAt":"2027-01-01T00:00:00Z"}}"#,
                #"{"state":"ready","usage":{"plan":"free","callsUsed":0,"callsIncluded":1}}"#,
                #"{"state":"ready","usage":{"plan":"pro","callsUsed":1}}"#] {check("invalid usage",parse(bad) == .unavailable)}
    check("dashboard",UsageParser.dashboard(Account.page))
    for u in ["http://mcp.desktopcommander.app/usage","https://mcp.desktopcommander.app.evil.example/","https://mcp.desktopcommander.app:444/","https://user@mcp.desktopcommander.app/"] {check("wrong origin",!UsageParser.dashboard(URL(string:u)))}
    check("version",parseVersion("v1.0.3") == [1,0,3])
    for s in ["v1.0","v1.0.3-rc1","v1..3","v-1.0.3"] {check("invalid version",parseVersion(s) == nil)}
    print("\(total-failed)/\(total) checks passed")
    return failed == 0 ? 0 : 1
}
if CommandLine.arguments.contains("--self-test") { exit(selfTest()) }
if CommandLine.arguments.contains("--startup-test") {
    do {
        guard AgentControl.startup, FileManager.default.fileExists(atPath:AgentControl.loginUI.path) else {throw AgentControl.error("Startup must already be enabled for this test.")}
        let before = try AgentControl.agents()
        let agent = try Data(contentsOf:AgentControl.loginJob)
        let ui = try Data(contentsOf:AgentControl.loginUI)
        do {
            try AgentControl.setStartup(false)
            guard !FileManager.default.fileExists(atPath:AgentControl.loginJob.path), !FileManager.default.fileExists(atPath:AgentControl.loginUI.path) else {throw AgentControl.error("Startup files were not removed.")}
            try AgentControl.setStartup(true)
            guard AgentControl.startup, FileManager.default.fileExists(atPath:AgentControl.loginUI.path), try AgentControl.agents() == before else {throw AgentControl.error("Startup restore or live agent continuity check failed.")}
            print("Startup off/on: both launch files removed and restored; live agent unchanged.")
        } catch {
            try agent.write(to:AgentControl.loginJob,options:.atomic)
            try ui.write(to:AgentControl.loginUI,options:.atomic)
            throw error
        }
        exit(0)
    } catch {print(error.localizedDescription); exit(2)}
}
if CommandLine.arguments.contains("--enable-startup") {
    do {try AgentControl.setStartup(true); print("Login agent and launcher configured; current connection unchanged."); exit(0)}
    catch {print(error.localizedDescription); exit(2)}
}
if CommandLine.arguments.contains("--check-agent") {
    do {let a = try AgentControl.agents(); print("Matched official agents: \(a.count)"); exit(a.isEmpty ? 1 : 0)}
    catch {print(error.localizedDescription); exit(2)}
}
let app = NSApplication.shared
let delegate = Companion()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
