import Foundation

@main struct SessionChecks {
  static func main() throws {
    let now = Date()
    var s = Session()
    s.start(now)
    precondition(s.remaining(now) == 3600)
    s.pause(now.addingTimeInterval(20))
    precondition(s.remaining() == 3580)
    s.start(now)
    s.finish()
    precondition(s.index == 1 && s.running)
    let saved = try JSONEncoder().encode(s)
    s = try JSONDecoder().decode(Session.self, from: saved)
    s.pause(now.addingTimeInterval(3581))
    precondition(s.ended && s.remaining() == 0)
    s.reset()
    precondition(s.tasks == ["Send the newsletter", ""])
    s.start()
    s.finish()
    precondition(s.ended)
    s.reset()
    s.start()
    precondition(s.planning && s.tasks.count == 2)
    print("Session checks passed")
  }
}
