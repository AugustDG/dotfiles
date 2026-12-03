// next-meeting: keeps ~/.cache/sketchybar/meetings.tsv up to date with the
// rest of today's meetings from macOS Calendar, then triggers SketchyBar's
// meetings_changed event. One line per meeting:
//
//   <start epoch>\t<end epoch>\t<title>\t<join URL or empty>
//
// Skips all-day events, cancelled events, and events you declined. Runs as a
// LaunchAgent so macOS asks for Calendar access for this helper itself; without
// access it exits cleanly, so kickstart the agent after granting it.
// Rewrites the file when the calendar changes and every five minutes.

import EventKit
import Foundation

let store = EKEventStore()
let cacheDir = FileManager.default.homeDirectoryForCurrentUser
  .appendingPathComponent(".cache/sketchybar", isDirectory: true)
let cacheFile = cacheDir.appendingPathComponent("meetings.tsv")

let joinPattern = try! NSRegularExpression(
  pattern: #"https://(meet\.google\.com|[\w.-]*zoom\.us|teams\.microsoft\.com|teams\.live\.com|app\.slack\.com/huddle|[\w.-]*webex\.com|whereby\.com|around\.co)[^\s"<>)]*"#,
  options: .caseInsensitive)

func joinURL(_ event: EKEvent) -> String {
  let candidates = [event.url?.absoluteString, event.location, event.notes].compactMap { $0 }
  for text in candidates {
    let range = NSRange(text.startIndex..., in: text)
    if let match = joinPattern.firstMatch(in: text, range: range), let r = Range(match.range, in: text) {
      return String(text[r])
    }
  }
  return ""
}

func declined(_ event: EKEvent) -> Bool {
  event.attendees?.first(where: { $0.isCurrentUser })?.participantStatus == .declined
}

func clean(_ s: String) -> String {
  s.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ")
}

func write() {
  let now = Date()
  let endOfDay = Calendar.current.startOfDay(for: now).addingTimeInterval(24 * 3600)
  let predicate = store.predicateForEvents(withStart: now, end: endOfDay, calendars: nil)
  let lines = store.events(matching: predicate)
    .filter { !$0.isAllDay && $0.status != .canceled && !declined($0) && $0.endDate > now }
    .sorted { $0.startDate < $1.startDate }
    .map { e in
      [String(Int(e.startDate.timeIntervalSince1970)), String(Int(e.endDate.timeIntervalSince1970)),
       clean(e.title ?? "Untitled"), joinURL(e)].joined(separator: "\t")
    }
  try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
  let text = lines.isEmpty ? "" : lines.joined(separator: "\n") + "\n"
  try? text.write(to: cacheFile, atomically: true, encoding: .utf8)

  let trigger = Process()
  trigger.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/sketchybar")
  trigger.arguments = ["--trigger", "meetings_changed"]
  try? trigger.run()
}

func start() {
  write()
  NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { _ in
    write()
  }
  Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { _ in write() }
}

store.requestFullAccessToEvents { granted, error in
  DispatchQueue.main.async {
    guard granted else {
      FileHandle.standardError.write("next-meeting: no Calendar access (\(error?.localizedDescription ?? "denied"))\n".data(using: .utf8)!)
      exit(0)
    }
    start()
  }
}
RunLoop.main.run()
