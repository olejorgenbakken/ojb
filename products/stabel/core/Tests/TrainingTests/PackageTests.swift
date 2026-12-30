import Foundation
import Testing

@testable import Training

private let table: [Edible] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/foods.json").standardized
  return try! JSONDecoder().decode([Edible].self, from: Data(contentsOf: file))
}()

/// Invented packages: the height and the text of each line, and a part of the names of the foods that
/// are right.
private let packs: [(String, [(Double, String)], [String])] = [
  (
    "lettmelk",
    [
      (3, "TINE"), (8, "Lettmelk"), (5, "1,0 % fett"), (2, "1 liter"),
      (2, "Pasteurisert og homogenisert"),
    ], ["Milk, semi-skimmed, 1"]
  ),
  (
    "helmelk", [(4, "Q"), (8, "Helmelk"), (3, "3,5 % fett"), (2, "Best før 12.01")], ["Milk, whole"]
  ),
  (
    "jordbæryoghurt",
    [(4, "TINE"), (7, "Yoghurt"), (6, "Jordbær"), (2, "Med ekte bær"), (2, "4 x 125 g")],
    ["Yoghurt, strawberr", "Yoghurt, with strawberr"]
  ),
  (
    "jordbæryoghurt sammen", [(7, "Jordbæryoghurt"), (2, "500 g")],
    ["Yoghurt, strawberr", "Yoghurt, with strawberr"]
  ),
  (
    "kyllingfilet",
    [(4, "Prior"), (8, "Kyllingfilet"), (3, "Naturell"), (2, "Uten skinn"), (2, "ca 700 g")],
    ["Chicken, fillet", "Chicken fillet"]
  ),
  (
    "kyllingfilet delt", [(4, "Prior"), (8, "Kylling-"), (8, "filet"), (2, "ca 700 g")],
    ["Chicken, fillet", "Chicken fillet"]
  ),
  (
    "laksefilet", [(5, "Lerøy"), (8, "Laksefilet"), (3, "Norsk oppdrettslaks"), (2, "4 stk")],
    ["Salmon"]
  ),
  (
    "makrell i tomat", [(5, "Stabburet"), (8, "Makrell i tomat"), (3, "Rik på omega-3")],
    ["Mackerel, in tomato", "Mackerel fillet, in tomato", "Mackerel in tomato"]
  ),
  ("leverpostei", [(5, "Gilde"), (8, "Leverpostei"), (2, "Ovnsbakt")], ["Liver paste"]),
  (
    "brunost", [(6, "TINE"), (7, "Gudbrandsdalsost"), (3, "35 % fett"), (2, "500 g")],
    ["Whey cheese", "Cheese, whey", "Brown", "Gudbrandsdal"]
  ),
  ("norvegia", [(3, "TINE"), (8, "Norvegia"), (3, "27 % fett"), (2, "Skorpefri")], ["Norvegia"]),
  (
    "cola uten sukker", [(8, "Cola"), (4, "Uten sukker"), (2, "1,5 l")],
    ["Soft drink, cola, artificially", "Soft drink, cola, with artificial", "cola"]
  ),
  ("cola", [(8, "Cola"), (2, "Original taste"), (2, "0,5 l")], ["cola"]),
  (
    "appelsinjuice",
    [(5, "Sunniva"), (8, "Appelsinjuice"), (3, "100 % juice"), (2, "Med fruktkjøtt")],
    ["Orange juice"]
  ),
  ("eplejuice", [(8, "Eplejuice"), (3, "Fra konsentrat")], ["Apple juice"]),
  (
    "havregryn",
    [(5, "AXA"), (8, "Havregryn"), (3, "Store"), (3, "100 % fullkorn"), (2, "1,1 kg")],
    ["Rolled oats"]
  ),
  (
    "knekkebrød", [(6, "Wasa"), (8, "Knekkebrød"), (6, "Husman"), (2, "520 g")],
    ["Crisp bread", "Crispbread"]
  ),
  (
    "spaghetti", [(6, "Sopps"), (8, "Spaghetti"), (2, "Koketid 10 min"), (2, "500 g")],
    ["Spaghetti", "Pasta"]
  ),
  ("jasminris", [(6, "Eldorado"), (8, "Jasminris"), (2, "1 kg")], ["Rice"]),
  (
    "hakkede tomater",
    [(5, "Mutti"), (8, "Hakkede tomater"), (3, "Chopped tomatoes"), (2, "400 g")], ["Tomato"]
  ),
  (
    "tunfisk i vann", [(5, "Eldorado"), (8, "Tunfisk i vann"), (3, "Tuna in water"), (2, "185 g")],
    ["Tuna"]
  ),
  (
    "kikerter", [(5, "GoGreen"), (8, "Kikerter"), (3, "Chickpeas"), (2, "380 g")],
    ["Chickpea", "Chick peas"]
  ),
  ("peanøttsmør", [(4, "Mills"), (8, "Peanøttsmør"), (3, "Crunchy")], ["Peanut butter"]),
  ("smør", [(5, "TINE"), (8, "Smør"), (2, "500 g")], ["Butter"]),
  (
    "rømme", [(5, "TINE"), (8, "Lettrømme"), (4, "18 % fett"), (2, "300 g")],
    ["Cream, sour, low-fat"]
  ),
  (
    "cottage cheese", [(5, "TINE"), (8, "Cottage Cheese"), (3, "Mager"), (3, "2 % fett")],
    ["Cottage cheese", "Cheese, cottage"]
  ),
  ("skyr", [(6, "Q"), (8, "Skyr"), (4, "Naturell"), (3, "Høyt proteininnhold")], ["Skyr"]),
  (
    "mørk sjokolade", [(6, "Freia"), (8, "Mørk sjokolade"), (6, "70 % kakao"), (2, "100 g")],
    ["Chocolate, dark"]
  ),
  ("melkesjokolade", [(6, "Freia"), (8, "Melkesjokolade"), (2, "200 g")], ["Chocolate bar, milk"]),
  (
    "potetgull", [(8, "Maarud"), (7, "Potetgull"), (6, "Salt & pepper"), (2, "250 g")],
    ["Potato chips", "Potato crisps"]
  ),
  (
    "kjøttdeig",
    [(5, "Gilde"), (8, "Kjøttdeig"), (3, "av storfe"), (3, "14 % fett"), (2, "400 g")],
    ["Minced", "minced", "Beef"]
  ),
  (
    "karbonadedeig", [(8, "Karbonadedeig"), (3, "5 % fett"), (2, "400 g")],
    ["Minced", "minced", "Beef"]
  ),
  (
    "fiskekaker", [(5, "Fiskemannen"), (8, "Fiskekaker"), (2, "Av hvitfisk")],
    ["Fish cake", "Fish burger", "Fish"]
  ),
  ("grove rundstykker", [(5, "Hatting"), (8, "Grove rundstykker"), (2, "6 stk")], ["Rolls"]),
  ("kneipp", [(5, "Bakehuset"), (8, "Kneippbrød"), (2, "750 g")], ["Bread"]),
  ("gulrot", [(5, "Bama"), (8, "Gulrøtter"), (3, "Norske"), (2, "1 kg")], ["Carrot"]),
  ("erter fryst", [(5, "Findus"), (8, "Erter"), (3, "Dypfryst"), (2, "450 g")], ["Peas", "Pea"]),
  ("vaniljeis", [(5, "Diplom-Is"), (8, "Vaniljeis"), (2, "2 liter")], ["Ice cream"]),
  ("honning", [(5, "Honningcentralen"), (8, "Norsk honning"), (2, "350 g")], ["Honey"]),
  ("jordbærsyltetøy", [(5, "Lerum"), (8, "Jordbærsyltetøy"), (3, "50 % bær")], ["Strawberry jam"]),
  (
    "syltetøy uten tilsatt sukker",
    [(5, "Nora"), (7, "Jordbær"), (5, "Uten tilsatt sukker"), (4, "syltetøy")], ["Jam"]
  ),
  ("egg", [(5, "Prior"), (8, "Egg"), (3, "Frittgående høner"), (2, "12 stk")], ["Egg"]),
  ("majones", [(6, "Mills"), (8, "Ekte Majones"), (2, "Hjemmelaget smak")], ["Mayonnaise"]),
  ("ketchup", [(8, "Heinz"), (7, "Tomato Ketchup"), (2, "570 g")], ["Ketchup", "ketchup"]),
  (
    "olivenolje", [(6, "Ybarra"), (8, "Extra virgin olivenolje"), (2, "500 ml")],
    ["Olive oil", "Oil, olive"]
  ),
  ("misread", [(5, "TlNE"), (8, "Letlmelk"), (5, "1,0 % fett")], ["Milk, semi-skimmed, 1"]),
  ("misread 2", [(8, "Leverposlei"), (2, "Ovnsbakt")], ["Liver paste"]),
  ("swedish", [(6, "Arla"), (8, "Mjölk"), (3, "Maito"), (3, "3 % fett")], ["Milk"]),
  ("danish", [(6, "Arla"), (8, "Letmælk"), (3, "1,5 % fedt")], ["Milk"]),
  (
    "english", [(6, "Barilla"), (8, "Whole wheat spaghetti"), (2, "Al dente 9 min")],
    ["Spaghetti", "Pasta"]
  ),
  (
    "with ingredients",
    [
      (5, "Go"), (8, "Hummus"),
      (2, "Ingredienser: kikerter, vann, sesampasta, rapsolje, sitronsaft"),
      (2, "hvitløk, salt, konserveringsmiddel"),
    ], ["Hummus"]
  ),
  // Not in the table, so none of these may be taken as certain.
  ("shampoo", [(6, "Define"), (8, "Shampoo"), (3, "Volum")], []),
  ("dog food", [(6, "Appetitt"), (8, "Hundemat"), (4, "Kylling og ris")], []),
  (
    "banansmoothie med spinat", [(8, "Smoothie"), (5, "Banan, spinat"), (2, "250 ml")], ["Smoothie"]
  ),
  ("proteinbar", [(6, "Barebells"), (5, "Salty Peanut"), (3, "20 g protein")], []),
  ("vaskemiddel", [(8, "Zalo"), (4, "Oppvaskmiddel"), (3, "Sitron")], []),
  (
    "only ingredients",
    [(2, "Ingredienser: hvetemel, vann, gjær, salt, rapsolje"), (2, "emulgator, melkepulver")], []
  ),
  (
    "kvarg",
    [(5, "Q"), (8, "Kvarg"), (4, "Vanilje"), (2, "0,2 % fett"), (2, "Høyt innhold av protein")],
    ["Quark", "quark", "Kvarg"]
  ),
  ("kesam", [(5, "TINE"), (8, "Kesam"), (4, "Original"), (2, "300 g")], ["Quark", "Kesam"]),
  (
    "fløte", [(5, "TINE"), (8, "Kremfløte"), (4, "38 % fett"), (2, "3 dl")],
    ["Cream, whipping", "Cream, 3", "Cream"]
  ),
  ("matfløte", [(5, "Q"), (8, "Matfløte"), (4, "18 % fett")], ["Cream"]),
  ("brie", [(8, "Brie"), (3, "Président"), (2, "60 % fett i tørrstoff")], ["Brie"]),
  ("mozzarella", [(5, "Galbani"), (8, "Mozzarella"), (2, "125 g")], ["ozzarella"]),
  ("fetaost", [(8, "Feta"), (3, "Gresk salatost"), (2, "200 g")], ["Feta", "feta"]),
  ("parmesan", [(8, "Parmigiano Reggiano"), (2, "Lagret 24 måneder")], ["Parmesan", "parmesan"]),
  ("kokt skinke", [(5, "Gilde"), (8, "Kokt skinke"), (3, "110 g")], ["am, ", "Ham"]),
  ("salami", [(5, "Grilstad"), (8, "Strandasalami"), (2, "Skivet")], ["alami"]),
  ("bacon", [(6, "Gilde"), (8, "Bacon"), (2, "i skiver"), (2, "3 x 100 g")], ["acon"]),
  ("grillpølser", [(6, "Gilde"), (8, "Grillpølser"), (2, "600 g")], ["ausage"]),
  ("wienerpølser", [(5, "Leiv Vidar"), (8, "Wienerpølser")], ["ausage"]),
  (
    "kjøttkaker",
    [(6, "Fjordland"), (8, "Kjøttkaker"), (4, "i brun saus"), (2, "med poteter og ertestuing")],
    ["eat ball", "eatball", "Meat"]
  ),
  ("torskefilet", [(6, "Findus"), (8, "Torskefilet"), (3, "Naturell"), (2, "Fryst")], ["Cod"]),
  (
    "fiskepinner", [(6, "Findus"), (8, "Fiskepinner"), (2, "10 stk")],
    ["Fish finger", "Fish stick"]
  ),
  ("reker", [(8, "Reker"), (4, "Kokte, med skall"), (2, "1 kg")], ["Shrimp", "Prawn"]),
  ("kaviar", [(5, "Mills"), (8, "Kaviar"), (3, "Original")], ["aviar", "Cod roe"]),
  (
    "røkt laks", [(6, "Salma"), (8, "Røkt laks"), (2, "100 g skiver")],
    ["Salmon, smoked", "Salmon, cold-smoked", "moked"]
  ),
  ("grovbrød", [(5, "Mesterbakeren"), (8, "Grovbrød"), (3, "80 % grovt")], ["Bread"]),
  (
    "tortilla", [(6, "Old El Paso"), (8, "Tortilla"), (3, "Wheat flour"), (2, "8 stk")], ["ortilla"]
  ),
  ("müsli", [(6, "AXA"), (8, "Müsli"), (5, "Bær"), (2, "Fullkorn")], ["uesli", "usli", "üsli"]),
  (
    "cornflakes", [(6, "Kellogg's"), (8, "Corn Flakes"), (2, "500 g")], ["orn flakes", "ornflakes"]
  ),
  ("hvetemel", [(6, "Møllerens"), (8, "Hvetemel"), (3, "Siktet"), (2, "2 kg")], ["Wheat flour"]),
  ("sukker", [(6, "Dansukker"), (8, "Sukker"), (2, "1 kg")], ["Sugar"]),
  ("rapsolje", [(6, "Eldorado"), (8, "Rapsolje"), (2, "1 liter")], ["Oil, rapeseed", "apeseed"]),
  ("linser", [(5, "GoGreen"), (8, "Røde linser"), (3, "Red lentils")], ["Lentil"]),
  ("mais", [(6, "Green Giant"), (8, "Mais"), (3, "Original"), (2, "150 g")], ["orn", "aize"]),
  (
    "tomatsuppe", [(6, "Toro"), (8, "Tomatsuppe"), (2, "med makaroni"), (2, "4 porsjoner")],
    ["omato soup", "Soup, tomato"]
  ),
  ("pesto", [(6, "Barilla"), (8, "Pesto"), (6, "Genovese"), (2, "190 g")], ["Pesto", "pesto"]),
  ("sennep", [(6, "Idun"), (8, "Sennep"), (2, "Grov")], ["ustard"]),
  ("iste", [(8, "Lipton"), (7, "Iste"), (5, "Fersken")], ["ced tea", "Ice tea", "ea, "]),
  (
    "mineralvann", [(8, "Farris"), (4, "Naturlig mineralvann"), (2, "0,5 l")],
    ["ineral water", "Water"]
  ),
  ("øl", [(8, "Ringnes"), (6, "Pilsner"), (4, "4,7 % vol")], ["Beer"]),
  ("havredrikk", [(8, "Oatly"), (6, "Havredrikk"), (3, "Kalsium")], ["Oat", "oat"]),
  ("mandler", [(8, "Mandler"), (3, "Naturell"), (2, "200 g")], ["lmond"]),
  ("cashew", [(8, "Cashewnøtter"), (4, "Ristet og saltet")], ["ashew"]),
  ("rosiner", [(6, "Sun-Maid"), (8, "Rosiner"), (2, "250 g")], ["aisin"]),
  ("frossenpizza", [(8, "Grandiosa"), (4, "Original"), (3, "Steinovnsbakt pizza")], ["Pizza"]),
  (
    "taco krydder", [(6, "Santa Maria"), (8, "Taco"), (6, "Seasoning mix")],
    ["aco spice", "aco season", "Taco"]
  ),
  ("tannkrem", [(8, "Solidox"), (4, "Tannkrem"), (3, "Mint")], []),
  ("kattemat", [(8, "Whiskas"), (5, "med laks"), (2, "i saus")], []),
  ("vegansk burger", [(8, "Vegansk"), (6, "Burger")], ["urger"]),
  ("svinekoteletter", [(8, "Svinekoteletter")], ["Pork"]),
  ("hvitløksbaguett", [(8, "Hvitløksbaguett")], ["aguette", "Bread"]),
  ("pastiller", [(8, "Fisherman's Friend"), (4, "Mint")], []),
  ("shampoo med eple", [(8, "Head & Shoulders"), (5, "Eple"), (4, "Shampoo")], []),
  ("dusjsåpe", [(8, "Dove"), (5, "Kokos"), (4, "Dusjsåpe")], []),
  ("batterier", [(8, "Duracell"), (4, "AA")], []),
  ("tyggegummi", [(8, "Extra"), (5, "Sukkerfri tyggegummi"), (4, "Spearmint")], ["hewing gum"]),
]
/// Reads letters wrong, and loses lines, as a camera does.
private struct Blur: RandomNumberGenerator {
  var state: UInt64
  mutating func next() -> UInt64 {
    state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return state ^ (state >> 29)
  }
  mutating func frame(_ lines: [Package.Line]) -> [Package.Line] {
    lines.compactMap { line in
      guard Int.random(in: 0..<10, using: &self) > 0 else { return nil }
      var letters = Array(line.text)
      if Int.random(in: 0..<4, using: &self) == 0 {
        letters[Int.random(in: letters.indices, using: &self)] = "lnaeiort".randomElement(
          using: &self)!
      }
      return .init(
        text: String(letters), height: line.height * .random(in: 0.9...1.1, using: &self))
    }
  }
}

@Suite struct FoodFromAPackage {
  private static let empty = Package(table)
  private func find(_ lines: [(Double, String)], blur: UInt64? = nil) -> Package.Match? {
    var package = Self.empty
    var blur = blur.map(Blur.init)
    let lines = lines.map { Package.Line(text: $0.1, height: $0.0) }
    // Eight seconds, which is when the page says that nothing was found.
    for _ in 0..<32 {
      if let match = package.read(blur?.frame(lines) ?? lines) { return match }
    }
    return nil
  }
  private func score(blur: UInt64? = nil) -> (
    first: Int, listed: Int, certain: Int, wrong: [String]
  ) {
    var all = (first: 0, listed: 0, certain: 0, wrong: [String]())
    for (name, lines, right) in packs {
      let foods = find(lines, blur: blur)?.foods ?? []
      func isRight(_ food: Edible) -> Bool { right.contains { food.name.contains($0) } }
      if let first = foods.first, isRight(first) { all.first += 1 }
      if foods.contains(where: isRight) { all.listed += 1 }
      if foods.count == 1 {
        if isRight(foods[0]) {
          all.certain += 1
        } else {
          all.wrong.append("\(name): \(foods[0].name)")
        }
      }
    }
    return all
  }
  @Test func theRightFoodIsFoundAndAWrongOneIsNeverAlone() {
    let clear = score()
    #expect(clear.wrong == [] && clear.first >= 85 && clear.listed >= 88 && clear.certain >= 27)
    // Twelve such rounds were tried when it was made, and one is enough to see it break.
    let blurred = score(blur: 3)
    #expect(blurred.wrong == [] && blurred.first >= 80 && blurred.listed >= 83)
  }
  @Test func whatIsLeftOutAndTheShareDecide() throws {
    let cola = try #require(find([(8, "Cola"), (4, "Uten sukker")]))
    #expect(cola.foods.map(\.name) == ["Soft drinks, cola drinks, artificially sweetened"])
    for share in ["0,5", "1,0"] {
      let milk = try #require(find([(4, "TINE"), (8, "Lettmelk"), (5, "\(share) % fett")]))
      #expect(milk.foods[0].name.contains("\(share) % fat") && milk.foods[0].name.contains("Tine"))
    }
  }
  @Test func itWaitsUntilItHasHeldAndForgetsWhatWasBefore() {
    var package = Self.empty
    let honey = [Package.Line(text: "Honning", height: 8)]
    let raisins = [Package.Line(text: "Rosiner", height: 8)]
    #expect(package.read(honey) == nil && package.read(honey) == nil)
    var match: Package.Match?
    for _ in 0..<20 where match == nil { match = package.read(raisins) }
    #expect(match?.foods.map(\.name) == ["Raisins"] && match?.words == "Rosiner")
  }
  @Test func aNewFoodGetsTheLargestText() {
    let lines = [(2.0, "Nyhet"), (8, "Hundemat "), (7, "kylling"), (2, "3 kg")]
    #expect(Package.title(lines.map { .init(text: $0.1, height: $0.0) }) == "Hundemat kylling")
    #expect(
      find([(2, "Ingredienser: hvetemel, vann"), (2, "gjær, salt, rapsolje, sukker")]) == nil)
  }
}
