// Makes the foods the app starts with, with the same code as it updates them with. From library/:
//   xcrun swiftc -swift-version 6 ../core/Sources/Training/*.swift foods/main.swift \
//     -o build/foods && build/foods
import Foundation

let (data, _) = try await URLSession.shared.data(from: FoodTable.url)
let (norwegian, _) = try await URLSession.shared.data(from: FoodTable.norwegian)
let kinds = try FoodKinds(from: URL(filePath: "kinds.json"))
let foods = try FoodTable.read(data, norwegian: norwegian, kinds)
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
let lines = try foods.map { String(decoding: try encoder.encode($0), as: UTF8.self) }
try Data("[\n\(lines.joined(separator: ",\n"))\n]\n".utf8).write(to: URL(filePath: "foods.json"))
print("\(foods.count) foods")
