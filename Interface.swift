import AppKit
import SwiftUI

extension Groove {
  static let sea = Color(red: 0.02, green: 0.28, blue: 0.25)
  static let paper = Color(red: 1, green: 0.975, blue: 0.913)
  static let faded = Color(red: 0.43, green: 0.31, blue: 0.22)
  static func text(_ size: CGFloat = 15) -> Font { .custom("DialedText", fixedSize: size) }
  static func bold(_ size: CGFloat = 15) -> Font { .custom("DialedBold", fixedSize: size) }
}

struct SoftAction: ButtonStyle {
  var primary = false
  @Environment(\.isEnabled) var enabled
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(Groove.bold(14)).foregroundStyle(primary ? Groove.ivory : Groove.sea)
      .padding(.horizontal, 14).frame(minHeight: 32)
      .background(
        primary ? Groove.sea : Groove.sea.opacity(configuration.isPressed ? 0.18 : 0.07),
        in: Capsule()
      )
      .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.76 : 1)
  }
}

struct PaperStyle: TextFieldStyle {
  func _body(configuration: TextField<Self._Label>) -> some View {
    configuration.textFieldStyle(.plain).font(Groove.text(15)).padding(.horizontal, 13).padding(
      .vertical, 9
    )
    .background(Groove.paper, in: RoundedRectangle(cornerRadius: 13)).overlay(
      RoundedRectangle(cornerRadius: 13).strokeBorder(Groove.ink.opacity(0.20)))
  }
}

struct WriteLine: View {
  let title: String
  @Binding var value: String
  var icon: String?
  var actionIcon: String?
  var actionTitle = ""
  var unit: CGFloat = 1
  var autofocus = false
  var submit: (() -> Void)? = nil
  var action: (() -> Void)?
  @FocusState private var focused: Bool
  private var empty: Bool { value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
  var body: some View {
    HStack(spacing: 9 * unit) {
      if let icon {
        Image(systemName: icon).foregroundStyle(Groove.faded).font(.system(size: 16 * unit))
      }
      ZStack(alignment: .leading) {
        if value.isEmpty {
          Text(title).foregroundStyle(Groove.faded).lineLimit(1).minimumScaleFactor(0.78)
            .allowsHitTesting(false)
        }
        TextField("", text: $value).accessibilityLabel(title).textFieldStyle(.plain).focused(
          $focused
        ).onSubmit { if !empty { (submit ?? action)?() } }
      }.font(Groove.text(18 * unit)).frame(maxWidth: .infinity, alignment: .leading)
      if let actionIcon, let action {
        Button(action: action) {
          Image(systemName: actionIcon).font(.system(size: 16 * unit, weight: .bold))
            .frame(width: 36 * unit, height: 36 * unit).foregroundStyle(
              empty ? Groove.faded : Groove.ivory
            )
            .background(empty ? Groove.ink.opacity(0.07) : Groove.sea, in: Circle())
        }.buttonStyle(.plain).disabled(empty && actionIcon != "minus").help(actionTitle)
          .accessibilityLabel(actionTitle)
      } else if !value.isEmpty {
        Button {
          value = ""
        } label: {
          Image(systemName: "xmark.circle.fill").foregroundStyle(Groove.faded)
        }.buttonStyle(.plain).help("Clear")
      }
    }.padding(.leading, 17 * unit).padding(.trailing, 10 * unit).frame(height: 57 * unit)
      .background(Groove.paper, in: RoundedRectangle(cornerRadius: 19 * unit, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 19 * unit, style: .continuous).strokeBorder(
          focused ? Groove.teal : Groove.ink.opacity(0.22), lineWidth: focused ? 1.8 : 1)
      )
      .shadow(color: Groove.ink.opacity(0.06), radius: 3, y: 3).contentShape(Rectangle())
      .task(id: autofocus) {
        guard autofocus else { return }
        try? await Task.sleep(nanoseconds: 60_000_000)
        if !Task.isCancelled { focused = true }
      }
  }
}

struct StudioBar: View {
  @ObservedObject var m: Model
  var body: some View {
    HStack(spacing: 14) {
      Button {
        m.host?.openPage("Focus")
      } label: {
        TurtleMark().frame(width: 52, height: 48)
      }.help("Focus").accessibilityLabel("Focus")
      Spacer()
      ForEach(["Focus", "Later"], id: \.self) { name in
        let selected = m.page == name
        Button {
          m.host?.openPage(name)
        } label: {
          HStack(spacing: 5) {
            Text(name).font(Groove.bold(16))
          }.foregroundStyle(selected ? Groove.ink : Groove.faded).padding(.horizontal, 8).padding(
            .vertical, 10
          )
          .overlay(alignment: .bottom) {
            if selected {
              Curve().stroke(Groove.poppy, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(height: 6).padding(.horizontal, 7)
            }
          }
        }.keyboardShortcut(name == "Focus" ? "1" : "2", modifiers: .command)
      }
      Spacer()
      Button {
        m.host?.show(.island)
      } label: {
        Image(systemName: "capsule.inset.filled")
      }.help("Show island").accessibilityLabel("Show island")
      Button {
        m.host?.show(.floating)
      } label: {
        Image(systemName: "pip")
      }.help("Float above other apps").accessibilityLabel("Floating window")
      Button {
        m.host?.openPage("Visibility")
      } label: {
        Image(systemName: "slider.horizontal.3").frame(width: 32, height: 32)
      }.help("Visibility").accessibilityLabel("Visibility").keyboardShortcut(
        ",", modifiers: .command)
    }.font(.system(size: 16, weight: .medium)).buttonStyle(.plain).padding(.horizontal, 27).frame(
      height: 65)
  }
}
struct Curve: Shape {
  func path(in r: CGRect) -> Path {
    var p = Path()
    p.move(to: CGPoint(x: 0, y: r.height * 0.7))
    p.addQuadCurve(to: CGPoint(x: r.width, y: r.height * 0.65), control: CGPoint(x: r.midX, y: -1))
    return p
  }
}
struct Stripes: View {
  var body: some View {
    HStack(spacing: 2) {
      ForEach(0..<3, id: \.self) { i in
        Capsule().fill([Groove.poppy, Groove.orange, Groove.gold][i]).frame(
          width: 3, height: CGFloat(10 + i * 3))
      }
    }.rotationEffect(.degrees(19)).accessibilityHidden(true)
  }
}
struct LittlePlayer: View {
  @ObservedObject var m: Model
  var u: CGFloat
  var island: Bool
  var body: some View {
    HStack(spacing: 7 * u) {
      Button {
        m.host?.show(.dashboard)
      } label: {
        HStack(spacing: 7 * u) {
          TurtleMark(mascot: m.session.ended ? 6 : m.session.running ? 5 : 1).frame(
            width: (m.tucked ? 26 : 35) * u, height: (m.tucked ? 26 : 35) * u)
          if !m.tucked {
            Text(m.session.running || m.session.ended ? m.session.current : "Let’s lock in").font(
              Groove.bold(13 * u)
            ).lineLimit(1).truncationMode(.tail)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }.contentShape(Rectangle())
      }.help("Open Dialed")
      if m.tucked {
        Stripes().scaleEffect(u)
      } else {
        Button {
          if m.session.running { m.session.finish() } else { m.host?.show(.dashboard) }
        } label: {
          Image(systemName: m.session.running ? "checkmark" : "arrow.up.right").font(
            .system(size: 12 * u, weight: .heavy)
          ).foregroundStyle(Groove.ink).frame(width: 24 * u, height: 24 * u).background(
            Groove.gold, in: Circle())
        }.help(m.session.running ? "Mark done" : "Open Dialed")
      }
    }.buttonStyle(.plain).padding(.leading, 7 * u).padding(.trailing, 10 * u).frame(
      maxWidth: .infinity, maxHeight: .infinity
    )
    .foregroundStyle(island ? Groove.cream : Groove.ink).background(
      island ? Groove.sea : Groove.ivory, in: Capsule()
    )
    .contextMenu {
      Button("Open Dialed") { m.host?.show(.dashboard) }
      if m.session.mayUndo { Button("Undo last completion") { m.session.undoFinish() } }
      Button("Save a thought") { m.host?.openPage("Later") }
      Button("Hide") { m.host?.hide() }
    }
  }
}
