import AppKit
import SwiftUI

struct Pages: View {
  @ObservedObject var m: Model
  @AppStorage("animateStatus") var animateStatus = true
  @AppStorage("hideDock") var hideDock = false
  @AppStorage("hideStatus") var hideStatus = false
  @AppStorage("compactScale") var size = 1.0
  @AppStorage("invisible") var invisible = false
  @State var saveFeedback = ""
  private var text: Binding<String> {
    Binding(
      get: { m.session.laterDraft ?? "" },
      set: { value in
        m.session.laterDraft = value
        saveFeedback = ""
      })
  }
  @State var laterDetails = ""
  @State var showDetails = false
  @State var page = 0
  @State var query = ""

  var queue: [String] { m.session.backlog ?? [] }
  var filtered: [String] {
    queue.filter { query.isEmpty || $0.localizedCaseInsensitiveContains(query) }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text(m.page == "Later" ? "For later" : "Visibility").font(Groove.type(31))
        Spacer()
        if m.page == "Later" && (!queue.isEmpty || !query.isEmpty) {
          WriteLine(title: "Search", value: $query, icon: "magnifyingglass", unit: 0.74)
            .frame(width: 198).onChange(of: query) { _, _ in page = 0 }
        }
      }
      if m.page == "Later" { later } else { settings }
      Spacer(minLength: 0)
    }.sheet(isPresented: $showDetails) { DetailPages(text: laterDetails) }
      .padding(22).frame(maxWidth: 760, maxHeight: 520)
      .onChange(of: m.page) { _, _ in
        page = 0
        query = ""
        saveFeedback = ""
      }
  }
  func pager(_ count: Int, _ length: Int) -> some View {
    let n = max(1, (count + length - 1) / length)
    return HStack {

      Spacer()
      Button {
        page = max(0, page - 1)
      } label: {
        Image(systemName: "chevron.left")
      }.disabled(page <= 0)
      Text("\(min(page+1,n)) / \(n)").monospacedDigit()
      Button {
        page += 1
      } label: {
        Image(systemName: "chevron.right")
      }.disabled(page + 1 >= n)
    }
  }
  func add() {
    let item = m.session.laterDraft ?? ""
    switch m.session.stash(item) {
    case .saved:
      m.session.laterDraft = nil
      query = ""
      page = max(0, (queue.count - 1) / 4)
      saveFeedback = ""
    case .duplicate: saveFeedback = "Already in Focus or Later. Your draft is still here."
    case .empty: saveFeedback = "Enter a task first."
    case .tooLong: saveFeedback = "This is over 4,096 characters. Shorten it to save."
    }
  }
  func moveTask(_ task: String, _ i: Int) {
    guard !m.session.running else { return }
    if m.session.ended { m.session.reset() }
    guard m.session.tasks[i].count <= 4096 else {
      saveFeedback = "Shorten the current task before replacing it."
      return
    }
    guard !m.session.tasks.map(Session.clean).contains(task) else {
      saveFeedback = "This task is already in Focus."
      return
    }
    m.session.choose(task, slot: i)
    m.host?.openPage("Focus")
  }
  @ViewBuilder var later: some View {
    WriteLine(
      title: "Save a thought or task…", value: text, actionIcon: "plus",
      actionTitle: "Save for later", unit: 0.92, autofocus: true, action: add)
    if !saveFeedback.isEmpty {
      Text(saveFeedback).font(Groove.text(14)).foregroundStyle(Groove.poppy)
    }
    if filtered.isEmpty {
      VStack(spacing: 10) {
        if let image = Cast.images[1] {
          Image(nsImage: image).resizable().scaledToFit().frame(width: 130, height: 110)
        }
        Text(query.isEmpty ? "Nothing waiting." : "No matches.").font(Groove.type(21))
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    ForEach(Array(filtered.dropFirst(page * 4).prefix(4)), id: \.self) { task in
      HStack(spacing: 16) {
        Button {
          if m.session.running {
            laterDetails = task
            showDetails = true
          } else {
            moveTask(task, 0)
          }
        } label: {
          HStack(spacing: 10) {
            Image(systemName: m.session.running ? "tray" : "arrow.up.left").foregroundStyle(
              Groove.teal)
            Text(task).font(Groove.bold(16)).lineLimit(1).truncationMode(.middle)
            Spacer()
          }.contentShape(Rectangle())
        }.buttonStyle(.plain).help(m.session.running ? task : "Move to Focus: " + task)
        if !m.session.running {
          Button("Next") { moveTask(task, 1) }.buttonStyle(.plain).foregroundStyle(Groove.teal)
        }
        Menu {
          Button("Show full task") {
            laterDetails = task
            showDetails = true
          }
          Button("Copy") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(task, forType: .string)
          }
          Button("Remove", role: .destructive) {
            m.session.removeLater(task)
            page = min(page, max(0, (filtered.count - 1) / 4))
          }
        } label: {
          Image(systemName: "ellipsis.circle").frame(width: 24, height: 26)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel(
          "Options for " + task)
      }.frame(height: 26)
    }
    if let item = m.session.removed {
      HStack {
        Text("Removed “" + item + "”").lineLimit(1).truncationMode(.middle)
        Spacer()
        Button("Undo") {
          m.session.restoreLater()
          query = ""
          page = min(
            (m.session.backlog?.firstIndex(of: item) ?? 0) / 4, max(0, (queue.count - 1) / 4))
        }
        Button {
          m.session.removed = nil
          m.session.removedIndex = nil
        } label: {
          Image(systemName: "xmark")
        }.help("Dismiss")
      }.font(Groove.text(13))
    }
    if filtered.count > 4 { pager(filtered.count, 4) }
  }
  @ViewBuilder var settings: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text("Show Dialed in")
        Spacer()
        Toggle(
          "Dock",
          isOn: Binding(
            get: { !hideDock },
            set: {
              hideDock = !$0
              m.host?.configureAccess()
            }))
        Toggle(
          "Menu bar",
          isOn: Binding(
            get: { !hideStatus },
            set: {
              hideStatus = !$0
              m.host?.configureAccess()
            })
        ).padding(.leading, 16)
      }
      if !hideStatus {
        Toggle(isOn: $animateStatus) {
          Text("Animate the menu bar while I work").frame(maxWidth: .infinity, alignment: .leading)
        }
        .disabled(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
      }
      if hideDock && hideStatus { Text("Reopen Dialed in Finder to bring it back.").font(.callout) }
      HStack {
        Text("Window")
        Spacer()
        Button("Float") { m.host?.show(.floating) }.buttonStyle(SoftAction())
        Button("Island") { m.host?.show(.island) }.buttonStyle(SoftAction())
        Button("Hide") { m.host?.hide() }.buttonStyle(SoftAction())
      }
      HStack(spacing: 14) {
        Text("Size").frame(width: 120, alignment: .leading)
        Image(systemName: "minus")
        Slider(value: $size, in: 0.85...1.4)
        Image(systemName: "plus")
      }
      Toggle(isOn: $invisible) {
        Text("Show the island only when I hover").frame(maxWidth: .infinity, alignment: .leading)
      }
    }.toggleStyle(.switch)
  }
}
struct DetailPages: View {
  let text: String
  @Environment(\.dismiss) var dismiss
  @State private var index = 0
  var body: some View {
    let chars = Array(text)
    let last = max((chars.count - 1) / 240, 0)
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        Text("Saved task").font(Groove.type(24))
        Spacer()
        Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
      }
      Text(String(chars.dropFirst(index * 240).prefix(240))).textSelection(.enabled).font(
        Groove.text(17)
      ).frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
      HStack {
        Button("Copy whole task") {
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(text, forType: .string)
        }
        Spacer()
        if last > 0 {
          Button("←") { index -= 1 }.disabled(index == 0)
          Text("\(index+1) / \(last+1)")
          Button("→") { index += 1 }.disabled(index == last)
        }
      }
    }.padding(24).frame(width: 490).background(Groove.paper).foregroundStyle(Groove.ink)
      .buttonStyle(SoftAction())
  }
}
