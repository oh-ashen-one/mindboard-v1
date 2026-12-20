import AppKit
import SwiftUI

enum Layout: String, CaseIterable {
  case dashboard = "Dashboard"
  case floating = "Floating"
  case island = "Island"
  var icon: String {
    switch self {
    case .dashboard: return "macwindow"
    case .floating: return "pip"
    case .island: return "capsule.fill"
    }
  }
}

@MainActor final class Model: ObservableObject {
  @Published var session: Session {
    didSet { SessionStore().save(session) }
  }
  @Published var recoveryNotice = false
  @Published var page = "Focus"
  @Published var layout: Layout = .dashboard

  @Published var tucked = false
  weak var host: Host?
  init() {
    let loaded = SessionStore().load()
    session = loaded.0
    recoveryNotice = loaded.1
  }
}

struct PanelView: View {
  @ObservedObject var m: Model
  var s: Session { m.session }
  var compact: Bool { m.layout != .dashboard }
  var island: Bool { m.layout == .island }
  @AppStorage("compactScale") var compactScale = 1.0
  @AppStorage("invisible") var invisible = false
  var body: some View {
    Group {
      if compact {
        LittlePlayer(m: m, u: compactScale, island: island).opacity(m.tucked && invisible ? 0 : 1)
      } else {
        VStack(spacing: 0) {
          StudioBar(m: m)
          if m.page != "Focus" {
            Pages(m: m).frame(maxWidth: .infinity, maxHeight: .infinity)
          } else {
            GeometryReader { geo in
              let scale = min(1.65, max(0.84, min(geo.size.width / 900, geo.size.height / 480)))
              HStack(spacing: 32 * scale) {
                SnoozePortrait(done: s.ended, u: scale * 1.08, active: s.running).frame(
                  maxWidth: .infinity)
                FocusLine(m: m, u: scale).frame(
                  width: min(geo.size.width * 0.46, 410 * scale)
                )
                .offset(y: -25 * scale)
              }.padding(.horizontal, 36 * scale).frame(
                width: geo.size.width, height: geo.size.height
              ).background {
                Ribbons(u: scale).clipped()
              }
            }
          }
        }.background(Groove.cream).foregroundStyle(Groove.ink).tint(Groove.teal)
          .font(Groove.text()).buttonStyle(SoftAction()).textFieldStyle(PaperStyle()).environment(
            \.colorScheme, .light)
      }
    }
  }
}
@MainActor final class Host: NSObject, NSApplicationDelegate, NSWindowDelegate {
  let m = Model()
  var win: NSWindow!
  var status: NSStatusItem!
  var lastFrame: NSRect?
  var lastHover = Date()
  var monitor: NSScreen?
  var defaults: UserDefaults { .standard }
  func applicationDidFinishLaunching(_ note: Notification) {
    Groove.register()
    defaults.register(defaults: ["animateStatus": true])
    m.host = self
    let menu = NSMenu()
    let item = NSMenuItem()
    menu.addItem(item)
    item.submenu = NSMenu()
    item.submenu?.addItem(
      withTitle: "Quit Dialed", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    let edit = NSMenuItem()
    menu.addItem(edit)
    edit.submenu = NSMenu(title: "Edit")
    for (title, action, key) in [
      ("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"),
      ("Select All", "selectAll:", "a"),
    ] { edit.submenu?.addItem(withTitle: title, action: Selector(action), keyEquivalent: key) }
    NSApp.mainMenu = menu
    configureAccess()
    show(Layout(rawValue: defaults.string(forKey: "layout") ?? "") ?? .dashboard)
    if m.recoveryNotice {
      let alert = NSAlert()
      alert.messageText = "Your last save couldn’t be opened."
      alert.informativeText =
        "Dialed kept the unreadable data and looked for an earlier copy. Check Focus and Later before continuing."
      if m.layout != .dashboard { show(.dashboard) }
      alert.beginSheetModal(for: win)
    }
    Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.tick() }
    }
  }
  func configureAccess() {
    NSApp.setActivationPolicy(defaults.bool(forKey: "hideDock") ? .accessory : .regular)
    if let status = status {
      NSStatusBar.system.removeStatusItem(status)
      self.status = nil
      syncIcon()
    }
    if !defaults.bool(forKey: "hideStatus") {
      status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
      syncIcon()
      status.button?.imagePosition = .imageLeading
      status.button?.action = #selector(openMenu)
      status.button?.target = self
    }
  }
  @objc func openMenu() {
    let menu = NSMenu()
    func add(_ title: String, _ action: Selector, _ check: Bool = false) {
      let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
      item.target = self
      item.state = check ? .on : .off
    }
    for l in Layout.allCases {
      add(l.rawValue, #selector(selectLayout(_:)), m.layout == l && win.isVisible)
    }
    add("Visibility", #selector(preferences))
    add(win.isVisible ? "Hide" : "Show", #selector(toggleWindow))
    menu.addItem(.separator())
    add("Show in Dock", #selector(toggleDock), !defaults.bool(forKey: "hideDock"))
    add("Show in Menu Bar", #selector(toggleStatus), true)
    menu.addItem(.separator())
    add("Give feedback on X…", #selector(feedback))
    add("Quit Dialed", #selector(quit))
    if let b = status.button {
      menu.popUp(positioning: nil, at: NSPoint(x: 0, y: b.bounds.height + 4), in: b)
    }
  }
  func openPage(_ name: String) {
    m.page = name
    if m.layout != .dashboard || !win.isVisible {
      show(.dashboard)
    } else {
      NSApp.activate(ignoringOtherApps: true)
      win.makeKeyAndOrderFront(nil)
    }
  }
  @objc func preferences() { openPage("Visibility") }
  @objc func feedback() {
    NSWorkspace.shared.open(URL(string: "https://x.com/ashen_one")!)
  }
  @objc func quit() { NSApp.terminate(nil) }
  @objc func toggleDock() {
    defaults.set(!defaults.bool(forKey: "hideDock"), forKey: "hideDock")
    configureAccess()
  }
  @objc func toggleStatus() {

    defaults.set(true, forKey: "hideStatus")
    configureAccess()
  }
  @objc func restoreStatus() {
    defaults.set(false, forKey: "hideStatus")
    configureAccess()
  }
  func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
    let menu = NSMenu()
    for l in Layout.allCases {
      let i = menu.addItem(
        withTitle: l.rawValue, action: #selector(selectLayout(_:)), keyEquivalent: "")
      i.target = self
    }
    let i = menu.addItem(
      withTitle: "Show in Menu Bar", action: #selector(restoreStatus), keyEquivalent: "")
    i.target = self
    return menu
  }
  @objc func selectLayout(_ item: NSMenuItem) {
    m.page = "Focus"
    show(Layout(rawValue: item.title) ?? .dashboard)
  }
  @objc func toggleWindow() { if win.isVisible { hide() } else { show(m.layout) } }
  func hide() { win.orderOut(nil) }
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    hide()
    return false
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    openPage("Focus")
    return false
  }
  var compactSize: Double {
    max(0.85, min(1.4, defaults.object(forKey: "compactScale") as? Double ?? 1))
  }
  func show(_ requested: Layout) {
    let layout: Layout = requested
    if layout != .dashboard {
      m.page = "Focus"
    }
    let screen = win?.screen ?? NSScreen.main ?? NSScreen.screens[0]
    if let old = win {
      if m.layout == .dashboard { lastFrame = old.frame }
      old.delegate = nil
      old.orderOut(nil)
      old.contentView = nil
      old.close()
    }
    monitor = screen
    m.layout = layout
    m.tucked = false
    lastHover = Date()
    defaults.set(layout.rawValue, forKey: "layout")
    let full = layout == .dashboard
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 900, height: 510),
      styleMask: full ? [.titled, .closable, .miniaturizable, .resizable] : [.borderless],
      backing: .buffered, defer: false)
    win = w
    w.isReleasedWhenClosed = false
    w.delegate = self
    w.title = "Dialed"
    w.appearance = NSAppearance(named: .aqua)
    if full { w.backgroundColor = NSColor(Groove.cream) }
    if full {
      w.minSize = NSSize(width: 760, height: 540)
      w.titleVisibility = .hidden
      w.titlebarAppearsTransparent = true
      w.setFrame(
        lastFrame
          ?? NSRect(
            x: screen.visibleFrame.midX - 450, y: screen.visibleFrame.midY - 265, width: 900,
            height: 560), display: false)
      w.setFrame(w.constrainFrameRect(w.frame, to: screen), display: false)
    } else {
      w.isOpaque = false
      w.backgroundColor = .clear
      w.hasShadow = true
      w.level = .floating
      w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
      w.isMovableByWindowBackground = layout == .floating
      if layout == .island {
        positionIsland()
      } else {
        w.setFrame(
          NSRect(
            x: screen.visibleFrame.minX + 20, y: screen.visibleFrame.maxY - 24 - 40 * compactSize,
            width: 262 * compactSize,
            height: 40 * compactSize), display: false)
      }
    }
    let view = NSHostingView(rootView: PanelView(m: m))
    view.sizingOptions = []
    w.contentView = view
    if !full { w.hasShadow = layout != .island }
    if full {
      NSApp.activate(ignoringOtherApps: true)
      w.makeKeyAndOrderFront(nil)
    } else {
      w.orderFrontRegardless()
    }
  }
  func positionIsland() {
    let f = (monitor ?? NSScreen.main!).visibleFrame
    win.ignoresMouseEvents = m.tucked && defaults.bool(forKey: "invisible")
    let width: CGFloat = (m.tucked ? 68 : 252) * compactSize
    let height: CGFloat = (m.tucked ? 29 : 38) * compactSize
    win.setFrame(
      NSRect(x: f.midX - width / 2, y: f.maxY - height - 3, width: width, height: height),
      display: true)
  }
  func reveal() {
    lastHover = Date()
    if m.tucked {
      m.tucked = false
      positionIsland()
    }
  }
  let motion = MenuMotion()
  func syncIcon() {
    let inUse = m.session.running
    motion.update(status?.button, inUse: inUse, motion: defaults.bool(forKey: "animateStatus"))
  }
  func tick() {
    syncIcon()
    guard m.layout == .island && win.isVisible else { return }
    if win.frame.insetBy(dx: -5, dy: -5).contains(NSEvent.mouseLocation) {
      reveal()
    } else if !m.tucked && Date().timeIntervalSince(lastHover) > 3 {
      m.tucked = true
      positionIsland()
    }
  }
  func applicationDidChangeScreenParameters(_ notification: Notification) {
    if m.layout == .island && win != nil {
      monitor = win.screen ?? NSScreen.main
      positionIsland()
    }
  }
}

@main struct Dialed {
  @MainActor static func main() {
    let app = NSApplication.shared
    let host = Host()
    app.delegate = host
    withExtendedLifetime(host) { app.run() }
  }
}
