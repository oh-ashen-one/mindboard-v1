import CoreText
import SwiftUI

enum Groove {
  static let ink = Color(red: 0.218, green: 0.104, blue: 0.066)
  static let cream = Color(red: 1, green: 0.934, blue: 0.797)
  static let ivory = Color(red: 1, green: 0.978, blue: 0.899)
  static let gold = Color(red: 1, green: 0.745, blue: 0.103)
  static let orange = Color(red: 1, green: 0.501, blue: 0.045)
  static let poppy = Color(red: 0.824, green: 0.215, blue: 0.065)
  static let teal = Color(red: 0.028, green: 0.405, blue: 0.395)
  static func register() {
    for face in ["Caprasimo-Regular", "DialedDisplay", "DialedText", "DialedBold"] {
      if let url = Bundle.main.url(forResource: face, withExtension: "ttf") {
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
      }
    }
  }
  static func type(_ pt: CGFloat) -> Font { .custom("DialedDisplay", fixedSize: pt) }
}

struct TurtleMark: View {
  var mascot = 1
  var body: some View {
    if Cast.images.indices.contains(mascot), let img = Cast.images[mascot] {
      Image(nsImage: img).resizable().scaledToFit().accessibilityLabel("Dialed")
    } else {
      Image(systemName: "tortoise.fill")
    }
  }
}
enum Cast {

  static let images: [NSImage?] =
    [nil]
    + (1...6).map { n in
      guard let url = Bundle.main.url(forResource: String(format: "%02d", n), withExtension: "webp")
      else { return nil }
      return NSImage(contentsOf: url)
    }
}
struct Star: Shape {
  func path(in rect: CGRect) -> Path {
    var p = Path()
    p.move(to: CGPoint(x: 0.5, y: 0))
    for i in 0..<4 {
      let angle = Double(i) * Double.pi / 2
      p.addQuadCurve(
        to: CGPoint(x: 0.5 + 0.5 * cos(angle), y: 0.5 + 0.5 * sin(angle)),
        control: CGPoint(x: 0.5, y: 0.5))
    }
    return p.applying(CGAffineTransform(scaleX: rect.width, y: rect.height))
  }
}

struct Ribbons: View {
  let u: CGFloat
  var body: some View {
    Canvas { ctx, sz in
      let y = sz.height / 2
      let x = sz.width * 0.248
      for (i, color) in [Groove.teal, Groove.gold, Groove.orange, Groove.poppy].enumerated() {
        let dy = (CGFloat(i) - 1.5) * 20 * u
        var p = Path()
        p.move(to: CGPoint(x: -10, y: y + 8 * u + dy))
        p.addLine(to: CGPoint(x: x - 202 * u, y: y + 8 * u + dy))
        p.addCurve(
          to: CGPoint(x: x, y: y + 93 * u + dy),
          control1: CGPoint(x: x - 98 * u, y: y + 8 * u + dy),
          control2: CGPoint(x: x - 140 * u, y: y + 93 * u + dy))
        p.addCurve(
          to: CGPoint(x: x + sz.width * 0.20, y: y + 155 * u + dy),
          control1: CGPoint(x: x + sz.width * 0.16, y: y + 93 * u + dy),
          control2: CGPoint(x: x + sz.width * 0.125, y: y + 155 * u + dy))
        p.addCurve(
          to: CGPoint(x: sz.width + 10, y: sz.height + 82 * u + dy),
          control1: CGPoint(x: sz.width * 0.79, y: y + 155 * u + dy),
          control2: CGPoint(x: sz.width * 0.67, y: sz.height + 82 * u + dy))
        ctx.stroke(p, with: .color(color), lineWidth: 21 * u)
      }
    }.allowsHitTesting(false).accessibilityHidden(true)
  }
}

struct SnoozePortrait: View {
  let done: Bool
  let u: CGFloat
  let active: Bool

  var body: some View {
    let pose = done ? 6 : active ? 5 : 1
    ZStack {
      if let image = Cast.images[pose] ?? Cast.images[1] {
        Image(nsImage: image).resizable().scaledToFit()
          .frame(width: 326 * u, height: 326 * u)
          .shadow(color: Groove.ink.opacity(0.16), radius: 6 * u, y: 7 * u)
      }
      Star().fill(Groove.gold).frame(width: 31 * u, height: 31 * u)
        .offset(x: -105 * u, y: -104 * u)
      Star().fill(Groove.poppy).frame(width: 17 * u, height: 17 * u)
        .offset(x: -133 * u, y: -83 * u)
      if done {
        Image(systemName: "checkmark.seal.fill").font(.system(size: 47 * u))
          .symbolRenderingMode(.palette).foregroundStyle(Groove.ivory, Groove.teal)
          .offset(x: 111 * u, y: 85 * u)
      } else {
        Star().fill(Groove.gold).frame(width: 22 * u, height: 22 * u)
          .offset(x: 125 * u, y: -79 * u)
      }
    }.frame(width: 302 * u, height: 286 * u).offset(y: -21 * u).accessibilityHidden(true)
  }
}

struct FocusLine: View {
  @State var showingWins = false
  @ViewBuilder var wins: some View {
    if !s.today.isEmpty {
      Button {
        showingWins = true
      } label: {
        Label("\(s.today.count) finished today", systemImage: "checkmark.seal.fill")
      }.foregroundStyle(Groove.sea)
        .popover(isPresented: $showingWins) {
          FinishedList(m: m, open: $showingWins)
        }
    }
  }
  func begin() {
    m.session.start()
  }
  @ObservedObject var m: Model
  var u: CGFloat
  @State var showNext = false
  var s: Session { m.session }
  var ready: Bool {
    s.tasks.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
  }
  func line(_ i: Int) -> some View {
    WriteLine(
      title: i == 0 ? "What do you want to finish?" : "What comes next?",
      value: Binding(
        get: { s.tasks.indices.contains(i) ? s.tasks[i] : "" },
        set: { value in
          if m.session.planning && m.session.tasks.indices.contains(i) {
            m.session.tasks[i] = value
          }
        }), actionIcon: i == 0 ? "arrow.right" : "minus",
      actionTitle: i == 0 ? "Lock in" : "Move to Later", unit: u,
      autofocus: i == 0 ? !showNext : showNext, submit: begin
    ) {
      if i == 0 {
        begin()
      } else if m.session.tasks.indices.contains(1) {
        let old = s.tasks[1]
        if old.count > 4096 { return }
        m.session.tasks[1] = ""
        m.session.stash(old)
        showNext = false
      }
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: (s.running || s.ended ? 12 : 18) * u) {
      HStack(spacing: 12 * u) {
        Text(s.planning ? "Let’s lock in." : s.ended ? "Nailed it!" : "Locked in.").font(
          Groove.type(47 * u)
        ).minimumScaleFactor(0.72).lineLimit(1)
        Star().fill(Groove.orange).frame(width: 26 * u, height: 26 * u)
      }
      if s.planning {
        line(0)
        if showNext || !s.tasks[1].isEmpty { line(1) }
        HStack(spacing: 17 * u) {
          if !ready {
            Menu {
              ForEach(
                [
                  "Review my lecture notes", "Write the weekly update", "Fix the login bug",
                  "Practice ordering tea in Mandarin",
                ], id: \.self
              ) { title in
                Button(title) { m.session.tasks[0] = title }
              }
            } label: {
              Label("Try an example", systemImage: "lightbulb")
            }
            .menuStyle(.borderlessButton).fixedSize()
          }
          if !showNext && s.tasks[1].isEmpty {
            Button {
              showNext = true
            } label: {
              Label("Add next", systemImage: "plus")
            }
          } else {
            Button {
              m.session.tasks.reverse()
              showNext = true
            } label: {
              Label("Swap", systemImage: "arrow.up.arrow.down")
            }
          }
          if !(s.backlog ?? []).isEmpty {
            Button {
              m.host?.openPage("Later")
            } label: {
              Image(systemName: "tray").help("Choose from Later")
            }
          }
        }.foregroundStyle(Groove.teal)
        if !showNext && s.tasks[1].isEmpty { wins }
      } else if s.ended {
        ForEach(s.tasks.indices, id: \.self) { i in
          Label(s.tasks[i], systemImage: "checkmark").lineLimit(1).help(s.tasks[i])
        }
        if let upcoming = s.backlog?.first {
          Text("Up next   " + upcoming).lineLimit(1).help(upcoming).foregroundStyle(Groove.faded)
        }
        HStack(spacing: 16) {
          Button {
            showNext = false
            if s.backlog?.first != nil { m.session.nextSaved() } else { m.session.reset() }
          } label: {
            Label(
              s.backlog?.first != nil ? "Use next" : "What’s next?", systemImage: "arrow.right")
          }
          if s.backlog?.first != nil { Button("Choose another") { m.host?.openPage("Later") } }
          if s.mayUndo { Button("Undo") { m.session.undoFinish() } }
        }.foregroundStyle(Groove.teal)
        wins
      } else {
        Text(s.current).font(Groove.bold(25 * u)).lineLimit(3)
          .minimumScaleFactor(0.75).help(s.current)
        if s.index + 1 < s.tasks.count {
          Text("Next   " + s.tasks[s.index + 1]).lineLimit(1).foregroundStyle(
            Groove.ink.opacity(0.72))
        }
        HStack(spacing: 14 * u) {
          Button {
            m.session.finish()
          } label: {
            Label("Done", systemImage: "checkmark.circle.fill")
          }.buttonStyle(SoftAction(primary: true)).keyboardShortcut(.return, modifiers: .command)
          if s.mayUndo { Button("Undo") { m.session.undoFinish() }.help("Undo last completion") }
          Button {
            m.session.reset()
          } label: {
            Image(systemName: "pencil").help("Change focus").accessibilityLabel("Change focus")
          }
        }
      }
    }.buttonStyle(.plain).font(Groove.bold(15 * u)).frame(
      maxWidth: .infinity, alignment: .leading
    )
  }
}

struct FinishedList: View {
  @ObservedObject var m: Model
  @Binding var open: Bool
  @State var page = 0
  var body: some View {
    let entries = Array(m.session.today.reversed())
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text("Finished today").font(Groove.type(23))
        Spacer()
        Button("Close") { open = false }
      }
      ForEach(entries.dropFirst(page * 4).prefix(4)) { entry in
        Label(entry.title, systemImage: "checkmark.circle.fill").font(Groove.text()).lineLimit(2)
          .help(entry.title)
      }
      if entries.count > 4 {
        HStack {
          Button("Previous") { page -= 1 }.disabled(page == 0)
          Spacer()
          Button("Next") { page += 1 }.disabled((page + 1) * 4 >= entries.count)
        }
      }
    }.padding(22).frame(width: 360).foregroundStyle(Groove.ink).background(Groove.ivory)
      .buttonStyle(SoftAction()).environment(\.colorScheme, .light)
  }
}
