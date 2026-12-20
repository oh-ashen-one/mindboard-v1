import Foundation

@main struct SessionChecks {
  static func main() {
    let name = "Dialed.Tests." + UUID().uuidString
    let prefs = UserDefaults(suiteName: name)!
    defer { prefs.removePersistentDomain(forName: name) }
    let store = SessionStore(prefs)
    var s = store.load().0
    s.start()
    precondition(s.planning)
    s.tasks = [" Read chapter 5 ", "Send the update"]
    precondition(s.stash("Read chapter 5") == .duplicate)
    precondition(s.stash("Fix login") == .saved)
    precondition(s.stash("Fix login") == .duplicate)
    precondition(s.stash(String(repeating: "a", count: 4097)) == .tooLong)
    s.removeLater("Fix login")
    s.restoreLater()
    s.laterDraft = "Learn Chinese"
    s.start()
    precondition(s.current == "Read chapter 5")
    s.choose("Fix login", slot: 0)
    precondition(s.current == "Read chapter 5")
    s.finish()
    store.save(s)
    s = store.load().0
    precondition(s.current == "Send the update" && s.laterDraft == "Learn Chinese")
    s.finish()
    precondition(s.ended && s.today.count == 2)
    s.undoFinish()
    precondition(s.current == "Send the update" && s.today.count == 1)
    s.finish()
    store.save(s)
    s.nextSaved()
    precondition(s.planning && s.tasks == ["Fix login", ""])
    prefs.set(Data([1, 2, 3]), forKey: "session")
    let (recovered, warning) = store.load()
    precondition(warning && recovered.current == "Send the update")
    s.tasks = ["  茶 ", "茶"]
    s.start()
    precondition(s.tasks == ["茶"])
    s.finish()
    s.reset()
    precondition(s.valid && s.planning && s.tasks == ["", ""])
    print("Dialed session checks passed")
  }
}
