import Foundation

struct Session: Codable {
  var tasks = ["Finish the launch film", "Send the newsletter"]
  var recent: [String]? = nil
  var minutes = 60
  var index = 0
  var deadline: Date?
  var paused: Int?
  var ended = false
  var running: Bool { deadline != nil }
  var planning: Bool { !ended && deadline == nil && paused == nil }
  var current: String {
    ended ? "Session complete" : tasks.indices.contains(index) ? tasks[index] : "Choose a priority"
  }
  var total: Int { minutes * 60 }
  func remaining(_ now: Date = .now) -> Int {
    guard let date = deadline else { return paused ?? total }
    return min(total, max(0, Int(ceil(date.timeIntervalSince(now)))))
  }
  mutating func start(_ now: Date = .now) {
    guard !ended else { return }
    let picked = tasks.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    guard !picked.isEmpty else { return }
    tasks = picked
    recent = Array((tasks + (recent ?? []).filter { !tasks.contains($0) }).prefix(6))
    deadline = now.addingTimeInterval(Double(paused ?? total))
    paused = nil
  }
  mutating func pause(_ now: Date = .now) {
    guard running else { return }
    paused = remaining(now)
    deadline = nil
    if paused == 0 { ended = true }
  }
  mutating func finish() {
    guard !planning && !ended else { return }
    if running && remaining() == 0 {
      pause()
      return
    }
    index += 1
    if index == tasks.count {
      pause()
      ended = true
    }
  }
  mutating func reset() {
    let pending = Array(tasks.dropFirst(index))
    self = Session(tasks: Array((pending + ["", ""]).prefix(2)), recent: recent, minutes: minutes)
  }
}
