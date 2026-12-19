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
    didSet {
      if let data = try? JSONEncoder().encode(session) {
        UserDefaults.standard.set(data, forKey: "session")
      }
    }
  }
  @Published var layout: Layout = .dashboard
  @Published var now = Date()
  @Published var tucked = false
  weak var host: Host?
  init() {
    session =
      UserDefaults.standard.data(forKey: "session").flatMap {
        try? JSONDecoder().decode(Session.self, from: $0)
      } ?? Session()
  }
  var time: String {
    let s = session.remaining(now)
    return String(format: "%02d:%02d", s / 60, s % 60)
  }
  func toggle() {
    if session.ended {
      session.reset()
      host?.show(.dashboard)
    } else if session.running {
      session.pause()
    } else if session.tasks.allSatisfy({
      $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }) {
      host?.show(.dashboard)
    } else {
      session.start()
    }
  }
}

struct PanelView: View {
  @ObservedObject var m: Model
  var s: Session { m.session }
  var compact: Bool { m.layout != .dashboard }
  var island: Bool { m.layout == .island }
  var body: some View {
    Group {
      if compact {
        HStack(spacing: 13) {
          if m.tucked {
            Circle().fill(.blue).frame(width: 6, height: 6)
            Text(m.time).monospacedDigit().font(.system(size: 12, weight: .medium))
          } else {
            Button {
              m.host?.show(.dashboard)
            } label: {
              Image(systemName: "arrow.up.left.and.arrow.down.right")
            }.help("Open dashboard")
            Text(s.current).font(.system(size: 14, weight: .medium)).lineLimit(1).frame(
              maxWidth: .infinity, alignment: .leading)
            Text(m.time).monospacedDigit().font(.system(size: 15, weight: .semibold))
            Button(action: m.toggle) {
              Image(
                systemName: s.ended ? "arrow.clockwise" : s.running ? "pause.fill" : "play.fill")
            }.help(s.ended ? "New session" : s.running ? "Pause" : "Start")
            if !s.planning && !s.ended {
              Button {
                m.session.finish()
              } label: {
                Image(systemName: "checkmark.circle.fill")
              }.foregroundStyle(.blue).help("Complete priority")
            }
            Button {
              m.host?.hide()
            } label: {
              Image(systemName: "minus")
            }.help("Hide Mindboard")
          }
        }.buttonStyle(.plain).padding(.horizontal, m.tucked ? 5 : 18).frame(
          maxWidth: .infinity, maxHeight: .infinity
        )
        .background(island ? Color.black : Color(nsColor: .windowBackgroundColor), in: Capsule())
        .foregroundStyle(island ? Color.white : Color.primary)
        .contentShape(Capsule()).onTapGesture {
          if m.tucked { m.host?.reveal() }
        }
      } else {
        VStack(spacing: 0) {
          HStack(spacing: 18) {
            Text("Mindboard").font(.headline)
            Spacer()
            ForEach(Layout.allCases, id: \.self) { layout in
              Button {
                m.host?.show(layout)
              } label: {
                Label(layout.rawValue, systemImage: layout.icon)
              }.foregroundStyle(m.layout == layout ? Color.blue : Color.secondary)
            }
            Button {
              m.host?.hide()
            } label: {
              Image(systemName: "eye.slash")
            }.help("Hide")
          }.buttonStyle(.plain).padding(.horizontal, 24).frame(height: 54)
          Divider()
          GeometryReader { geo in
            let scale = min(1.65, max(0.84, min(geo.size.width / 900, geo.size.height / 480)))
            HStack(spacing: 32 * scale) {
              VStack(spacing: 24 * scale) {
                ZStack {
                  Circle().stroke(Color.secondary.opacity(0.13), lineWidth: 5 * scale)
                  Circle().trim(from: 0, to: CGFloat(s.remaining(m.now)) / CGFloat(s.total)).stroke(
                    Color.blue, style: StrokeStyle(lineWidth: 5 * scale, lineCap: .round)
                  ).rotationEffect(.degrees(-90))
                  Text(m.time).font(.system(size: 56 * scale, weight: .light, design: .rounded))
                    .monospacedDigit()
                }.frame(width: 234 * scale, height: 234 * scale)
                if s.planning {
                  Picker("Duration", selection: $m.session.minutes) {
                    ForEach([30, 60, 90], id: \.self) { n in Text("\(n) min").tag(n) }
                  }.labelsHidden().pickerStyle(.segmented).frame(width: 225 * scale)
                } else if !s.ended {
                  Button("End session") {
                    m.session.pause()
                    m.session.ended = true
                  }.buttonStyle(.plain).foregroundStyle(.secondary)
                }
              }.frame(maxWidth: .infinity)
              VStack(alignment: .leading, spacing: 14 * scale) {
                Text(
                  s.planning
                    ? "Your priorities"
                    : s.ended
                      ? "\(s.index) of \(s.tasks.count) finished"
                      : s.running ? "In focus" : "Paused"
                ).font(.system(size: 30 * scale, weight: .semibold)).padding(.bottom, 6)
                ForEach(s.tasks.indices, id: \.self) { i in
                  HStack(spacing: 12) {
                    Image(systemName: i < s.index ? "checkmark.circle.fill" : "\(i+1).circle")
                      .foregroundStyle(i <= s.index ? Color.blue : Color.secondary)
                    if s.planning {
                      TextField(
                        i == 0 ? "First priority" : "Second priority (optional)",
                        text: Binding(
                          get: { m.session.tasks.indices.contains(i) ? m.session.tasks[i] : "" },
                          set: {
                            if m.session.tasks.indices.contains(i) {
                              m.session.tasks[i] = String($0.prefix(90))
                            }
                          })
                      ).textFieldStyle(.plain).onSubmit { if m.session.planning { m.toggle() } }
                      Menu {
                        ForEach(
                          Array(
                            (s.recent ?? [
                              "Finish the launch film", "Send the newsletter",
                              "Review the homepage", "Plan the next shoot",
                            ]).enumerated()), id: \.offset
                        ) { _, task in
                          Button(String(task.prefix(45))) { m.session.tasks[i] = task }
                        }
                        Divider()
                        Button("Clear priority") { m.session.tasks[i] = "" }
                      } label: {
                        Image(systemName: "chevron.down.circle")
                      }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help(
                        "Pick a priority")
                    } else {
                      Text(s.tasks[i]).lineLimit(2).strikethrough(i < s.index).frame(
                        maxWidth: .infinity, alignment: .leading
                      ).help(s.tasks[i])
                    }
                  }.font(.system(size: 16 * scale, weight: .medium)).padding(.horizontal, 15).frame(
                    height: 66 * scale
                  ).background(
                    Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14)
                  )
                  .overlay(
                    RoundedRectangle(cornerRadius: 14).strokeBorder(
                      i == s.index && !s.ended ? Color.blue : Color.secondary.opacity(0.16),
                      lineWidth: i == s.index ? 1.6 : 1))
                }
                HStack(spacing: 12) {
                  Button(action: m.toggle) {
                    Text(
                      s.planning
                        ? "Start session"
                        : s.ended ? "Plan next session" : s.running ? "Pause" : "Resume"
                    ).frame(maxWidth: .infinity).padding(.vertical, 12).background(
                      Color.blue, in: Capsule()
                    ).foregroundStyle(.white)
                  }
                  .disabled(
                    s.planning
                      && s.tasks.allSatisfy {
                        $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                      })
                  if !s.planning && !s.ended {
                    Button("Done") { m.session.finish() }.foregroundStyle(.blue)
                  }
                  if s.planning {
                    Button {
                      m.session.tasks.reverse()
                    } label: {
                      Image(systemName: "arrow.up.arrow.down")
                    }.help("Swap order")
                  }
                }.buttonStyle(.plain).font(.system(size: 15 * scale, weight: .medium)).padding(
                  .top, 4)
              }.frame(width: min(geo.size.width * 0.46, 410 * scale))
            }.padding(.horizontal, 36 * scale).frame(width: geo.size.width, height: geo.size.height)
          }
        }.background(Color(nsColor: .windowBackgroundColor))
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
    m.host = self
    let menu = NSMenu()
    let item = NSMenuItem()
    menu.addItem(item)
    item.submenu = NSMenu()
    item.submenu?.addItem(
      withTitle: "Quit Mindboard", action: #selector(NSApplication.terminate(_:)),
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
    Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.tick() }
    }
  }
  func configureAccess() {
    NSApp.setActivationPolicy(defaults.bool(forKey: "hideDock") ? .accessory : .regular)
    if let status = status {
      NSStatusBar.system.removeStatusItem(status)
      self.status = nil
    }
    if !defaults.bool(forKey: "hideStatus") {
      status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
      status.button?.image = NSImage(
        systemSymbolName: "timer", accessibilityDescription: "Mindboard")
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
    add(win.isVisible ? "Hide" : "Show", #selector(toggleWindow))
    menu.addItem(.separator())
    add("Show in Dock", #selector(toggleDock), !defaults.bool(forKey: "hideDock"))
    add("Show in Menu Bar", #selector(toggleStatus), true)
    menu.addItem(.separator())
    add("Quit Mindboard", #selector(quit))
    if let b = status.button {
      menu.popUp(positioning: nil, at: NSPoint(x: 0, y: b.bounds.height + 4), in: b)
    }
  }
  @objc func quit() { NSApp.terminate(nil) }
  @objc func toggleDock() {
    defaults.set(!defaults.bool(forKey: "hideDock"), forKey: "hideDock")
    configureAccess()
  }
  @objc func toggleStatus() {
    defaults.set(false, forKey: "hideDock")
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
  @objc func selectLayout(_ item: NSMenuItem) { show(Layout(rawValue: item.title) ?? .dashboard) }
  @objc func toggleWindow() { if win.isVisible { hide() } else { show(m.layout) } }
  func hide() { win.orderOut(nil) }
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    hide()
    return false
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    show(m.layout)
    return false
  }
  func show(_ layout: Layout) {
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
    w.title = "Mindboard"
    if full {
      w.minSize = NSSize(width: 700, height: 440)
      w.titleVisibility = .hidden
      w.titlebarAppearsTransparent = true
      w.setFrame(
        lastFrame
          ?? NSRect(
            x: screen.visibleFrame.midX - 450, y: screen.visibleFrame.midY - 265, width: 900,
            height: 530), display: false)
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
            x: screen.visibleFrame.minX + 20, y: screen.visibleFrame.maxY - 82, width: 424,
            height: 58), display: false)
      }
    }
    let view = NSHostingView(rootView: PanelView(m: m))
    view.sizingOptions = []
    w.contentView = view
    if full {
      NSApp.activate(ignoringOtherApps: true)
      w.makeKeyAndOrderFront(nil)
    } else {
      w.orderFrontRegardless()
    }
  }
  func positionIsland() {
    let f = (monitor ?? NSScreen.main!).visibleFrame
    let width: CGFloat = m.tucked ? 92 : 440
    let height: CGFloat = m.tucked ? 24 : 54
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
  func tick() {
    m.now = Date()
    if m.session.running && m.session.remaining() == 0 {
      m.session.pause()
      if m.layout == .island { reveal() }
    }
    status?.button?.title = m.session.running ? " " + m.time : ""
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

@main struct Mindboard {
  @MainActor static func main() {
    let app = NSApplication.shared
    let host = Host()
    app.delegate = host
    withExtendedLifetime(host) { app.run() }
  }
}
