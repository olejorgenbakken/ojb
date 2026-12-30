import Foundation
// Every track that can be offered on tracks 1 to 12, at each hour: which phenomena are there.
var there: [String: [String: Int]] = [:], firstBiome: [String: Int] = [:], laterCanyon = 0, later = 0
for hour in [Daytime.night, .morning, .midday, .evening] { for seed in UInt64(1)...400 {
  var run = Run(seed: seed); var rnd = SeededRandom(state: seed)
  for n in 1...12 { if run.stage == .ready { run.choose(.go) }
    if n == 1, hour == .midday { firstBiome["\(run.plan.biome) \(run.plan.weather)", default: 0] += 1 }
    var g = run.game(at: hour)
    if let p = g.track.phenomenon { there["\(p)", default: [:]]["\(hour) \(n == 1 ? "first" : "later")", default: 0] += 1 }
    if n > 1 { later += 1; if run.plan.biome == .canyon { laterCanyon += 1 } }
    var p = Pilot(taking: .left, skill: .good, seed: rnd.next()); while !g.isStopped { g.advance(by: 1.0/60, input: p.input(for: g)) }
    run.end(g); if run.stage == .won { run.choose(.endless) }; guard run.stage == .workshop else { break }
    while run.canChoose(.repair) { run.choose(.repair) }
    run.choose(.tracks); run.choose(.track(run.plans.indices.randomElement(using: &rnd)!)) } } }
print("first track:", firstBiome.sorted { $0.key < $1.key }); print("canyon later:", laterCanyon, "of", later)
for (k, v) in there.sorted(by: { $0.key < $1.key }) { print(k, v.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")) }
