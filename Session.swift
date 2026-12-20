import Foundation

struct Finished: Codable, Identifiable, Equatable {
  var id = UUID()
  let title: String
  let date: Date
}

struct Session: Codable {
  var tasks = ["", ""]
  var backlog: [String]? = nil
  var index = 0
  var engaged = false
  var finished: [Finished]?
  var laterDraft: String?
  var removed: String?
  var removedIndex: Int?
  var ended: Bool { engaged && index == tasks.count }
  var running: Bool { engaged && !ended }
  var planning: Bool { !engaged }
  var current: String {
    if ended { return "All done!" }
    guard tasks.indices.contains(index), !tasks[index].isEmpty else { return "Pick one thing" }
    return tasks[index]
  }
  var valid: Bool {
    if planning { return tasks.count == 2 && index == 0 }
    return (1...2).contains(tasks.count) && (0...tasks.count).contains(index)
      && !tasks.contains(where: { $0.isEmpty })
  }
  var today: [Finished] { (finished ?? []).filter { Calendar.current.isDateInToday($0.date) } }
  var mayUndo: Bool { engaged && index > 0 && finished?.last?.title == tasks[index - 1] }
  static func clean(_ text: String) -> String {
    text.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  mutating func start() {
    guard planning else { return }
    var picked = [String]()
    for task in tasks.map(Self.clean) where !task.isEmpty && !picked.contains(task) {
      picked.append(task)
    }
    guard !picked.isEmpty else { return }
    backlog?.removeAll { picked.contains($0) }
    tasks = picked
    engaged = true
  }
  mutating func finish(_ now: Date = .now) {
    guard running else { return }
    let entry = Finished(title: current, date: now)
    finished = Array(
      ((finished ?? []).filter { Calendar.current.isDate($0.date, inSameDayAs: now) } + [entry])
        .suffix(500))
    index += 1
  }
  mutating func undoFinish() {
    guard mayUndo, finished?.popLast() != nil else { return }
    index -= 1
  }
  mutating func reset() {
    let pending = Array(tasks.dropFirst(index))
    tasks = Array((pending + ["", ""]).prefix(2))
    index = 0
    engaged = false
  }
  enum SaveResult: Equatable { case saved, empty, duplicate, tooLong }
  @discardableResult mutating func stash(_ text: String) -> SaveResult {
    let value = Self.clean(text)
    guard !value.isEmpty else { return .empty }
    guard value.count <= 4096 else { return .tooLong }
    guard !tasks.dropFirst(index).map(Self.clean).contains(value), !(backlog ?? []).contains(value)
    else { return .duplicate }
    if backlog == nil { backlog = [] }
    backlog?.append(value)
    return .saved
  }
  mutating func choose(_ text: String, slot: Int) {
    guard planning, tasks.indices.contains(slot), !tasks.map(Self.clean).contains(text),
      backlog?.contains(text) == true
    else { return }
    let old = tasks[slot]
    guard old.count <= 4096 else { return }
    tasks[slot] = text
    backlog?.removeAll { $0 == text }
    stash(old)
  }
  mutating func removeLater(_ title: String) {
    guard let position = backlog?.firstIndex(of: title) else { return }
    removedIndex = position
    removed = backlog?.remove(at: position)
  }
  mutating func restoreLater() {
    guard let item = removed else { return }
    let offset = min(max(removedIndex ?? 0, 0), backlog?.count ?? 0)
    if !(backlog ?? []).contains(item) && !tasks.dropFirst(index).contains(item) {
      if backlog == nil { backlog = [] }
      backlog?.insert(item, at: offset)
    }
    removed = nil
    removedIndex = nil
  }
  mutating func nextSaved() {
    guard ended, let next = backlog?.first else { return }
    reset()
    choose(next, slot: 0)
  }
}

// Keep the previous valid snapshot and quarantine unreadable data rather than overwriting it.
struct Snapshot<Value: Codable> {
  let prefs: UserDefaults
  let key: String
  let fallback: Value
  let valid: (Value) -> Bool
  func decode(_ bytes: Data?) -> Value? {
    guard let bytes, let value = try? JSONDecoder().decode(Value.self, from: bytes), valid(value)
    else { return nil }
    return value
  }
  func load() -> (Value, Bool) {
    let primary = prefs.object(forKey: key)
    if let value = decode(primary as? Data) { return (value, false) }
    let backup = prefs.object(forKey: key + "Backup")
    guard primary != nil || backup != nil else { return (fallback, false) }
    if let primary { prefs.set(primary, forKey: key + "Unreadable") }
    if let recovered = decode(backup as? Data) {
      prefs.set(backup, forKey: key)
      return (recovered, true)
    }
    if let backup { prefs.set(backup, forKey: key + "BackupUnreadable") }
    return (fallback, true)
  }
  func save(_ value: Value) {
    guard valid(value), let data = try? JSONEncoder().encode(value) else { return }
    if let old = prefs.data(forKey: key), old != data, decode(old) != nil {
      prefs.set(old, forKey: key + "Backup")
    }
    prefs.set(data, forKey: key)
  }
}
struct SessionStore {
  let prefs: UserDefaults
  init(_ prefs: UserDefaults = .standard) { self.prefs = prefs }
  var session: Snapshot<Session> {
    Snapshot(prefs: prefs, key: "session", fallback: Session(), valid: { $0.valid })
  }
  func load() -> (Session, Bool) { session.load() }
  func save(_ value: Session) { session.save(value) }
}
