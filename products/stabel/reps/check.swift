// Counts sets by people the network was not trained on, with the counter the watch uses.
// Run where steps.bin and the four from `train 4 8000` are.
import Foundation

struct Rec: Codable { var start, n, subject: Int }
struct Lift: Codable { var rec, i, j, n: Int, name: String, subject: Int }
struct Index: Codable { var recs: [Rec], sets: [Lift] }

@main struct Check {
  static func main() throws {
    let index = try JSONDecoder().decode(
      Index.self, from: Data(contentsOf: URL(filePath: "steps.json")))
    let x = try Data(contentsOf: URL(filePath: "steps.bin")).withUnsafeBytes {
      Array($0.bindMemory(to: Float.self))
    }
    let networks = try (0..<4).map { try Data(contentsOf: URL(filePath: "part\($0).bin")) }
    func count(_ rec: Rec, _ steps: Range<Int>) -> Int {
      var counter = RepCounter(network: networks[rec.subject % 4])!
      for step in steps.clamped(to: 0..<rec.n) {
        let o = (rec.start + step) * 8
        let motion = RepCounter.Motion(
          pull: [x[o], x[o + 1], x[o + 2]], turn: [x[o + 3], x[o + 4], x[o + 5]])
        for _ in 0..<4 { counter.add(motion) }
      }
      return counter.reps
    }
    func say(_ name: String, _ off: [Int]) {
      let shares = (0...2).map { most in
        "±\(most) \(100 * off.filter { abs($0) <= most }.count / off.count) %"
      }
      print(name, off.count, "sets", shares.joined(separator: ", "))
    }
    // It listens from 20 seconds before the set until 3 seconds after.
    let sets = index.sets.filter { $0.name != "Russian Twist" }
    let off = sets.map { count(index.recs[$0.rec], $0.i - 250..<$0.j + 38) - $0.n }
    for name in Set(sets.map(\.name)).sorted() {
      say(name, zip(sets, off).filter { $0.0.name == name }.map(\.1))
    }
    say("All", off)
    // Whole minutes between the sets that are written down.
    var minutes: [Int] = []
    for (number, rec) in index.recs.enumerated() {
      let sets = index.sets.filter { $0.rec == number }.sorted { $0.i < $1.i }
      var from = 40
      for set in sets {
        for start in stride(from: from, through: set.i - 790, by: 750) {
          minutes.append(count(rec, start..<start + 750))
        }
        from = max(from, set.j + 40)
      }
    }
    let quiet = minutes.filter { $0 < 4 }.count
    print("Fewer than 4 in", 100 * quiet / minutes.count, "% of", minutes.count, "other minutes")
  }
}
