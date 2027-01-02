import SwiftUI

/// What the plan needs to know about a person, for any list. Apple Health fills in what it knows.
struct PersonFacts: View {
  @Binding var person: Person
  @Binding var kg: Double?
  var isTyping: FocusState<Bool>.Binding
  private let kitchen = Kitchen.shared
  @State private var isEmpty = false
  @State private var isFilling = false
  init(person: Binding<Person>, kg: Binding<Double?>, isTyping: FocusState<Bool>.Binding) {
    (_person, _kg, self.isTyping) = (person, kg, isTyping)
  }
  static var known: Double? { Kitchen.shared.diary.kg.map { ($0 * 10).rounded() / 10 } }
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    Section {
      if Health.isThere {
        Button("Fill from Apple Health", systemImage: "square.and.arrow.down") {
          Task { await fill() }
        }.disabled(isFilling)
      }
      // Without the weight the plan asks for it once, as none can be made from nothing.
      if !kitchen.careNeedsAnswer, Shown.weight.isOn || Self.known == nil {
        LabeledContent("Weight") { number("kg", $kg) }.labeledContentStyle(GreyValue())
      }
      LabeledContent("Height") { number("cm", $person.height) }.labeledContentStyle(GreyValue())
      if let birth = person.birth {
        DatePicker(
          "Born",
          selection: Binding {
            birth
          } set: {
            person.birth = $0
          }, in: ...Date.now,
          displayedComponents: .date)
      } else {
        LabeledContent("Born") {
          Button("Choose") {
            person.birth = Calendar.current.date(byAdding: .year, value: -30, to: .now)
          }
        }
      }
      Picker("Sex", selection: $person.sex) {
        Text("Not said").tag(Person.Sex?.none)
        Text("Female").tag(Person.Sex?.some(.female))
        Text("Male").tag(Person.Sex?.some(.male))
      }
      // A menu shows its choice on one line, and this one is long.
      if size.isAccessibilitySize {
        activity.pickerStyle(.navigationLink)
      } else {
        activity
      }
    } header: {
      Head("person.fill", "You")
    } footer: {
      if isEmpty {
        Text(
          "Apple Health gave nothing new. What it may share is in iPhone Settings, under Privacy and Security, Health."
        ).foregroundStyle(.secondary)
      } else if person.sex == nil {
        Text("Energy need is calculated with sex. Without it, the middle of the two is used.")
          .foregroundStyle(.secondary)
      }
    }.tint(.primary)
  }
  private func number(_ unit: String, _ value: Binding<Double?>) -> some View {
    HStack(spacing: 4) {
      TextField(unit, value: value, format: .number.precision(.fractionLength(0...1)))
        .keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused(isTyping)
        .monospacedDigit()
      if value.wrappedValue != nil { Text(unit) }
    }
  }
  private func fill() async {
    isFilling = true
    defer { isFilling = false }
    let (before, was) = (person, kg)
    await kitchen.connect(.facts)
    let found = await kitchen.facts(filling: person)
    withAnimation {
      person = found
      if was == nil { kg = Self.known }
      isEmpty = person == before && kg == was
    }
  }
  private var activity: some View {
    Picker("Activity", selection: $person.activity) {
      Text("From steps and training").tag(Person.Activity?.none)
      Text("Mostly sitting").tag(Person.Activity?.some(.inactive))
      Text("Some walking").tag(Person.Activity?.some(.low))
      Text("Active").tag(Person.Activity?.some(.active))
      Text("Very active").tag(Person.Activity?.some(.very))
    }
  }
}

/// How the plan is made, and the research behind each part.
struct FoodStudies: View {
  var body: some View {
    List {
      Section {
        ForEach(Study.food) { StudyRow(study: $0) }
      } footer: {
        Text(
          "How much protein to eat while losing weight, except for young adults who lift, and the limits for steps and cardio, whole days and how much the plan may change at once are the app's own judgement."
        ).foregroundStyle(.secondary)
      }
      FoodData()
    }
    .navigationTitle("Sources").navigationBarTitleDisplayMode(.inline)
  }
}

/// Who made the food data. The licences ask for this to be shown.
struct FoodData: View {
  var body: some View {
    Section {
      Link(destination: URL(string: "https://www.matvaretabellen.no")!) {
        source(
          "Matvaretabellen \(String(Kitchen.shared.year))",
          "Norwegian Food Safety Authority. CC BY 4.0, shortened.")
      }
      Link(destination: URL(string: "https://world.openfoodfacts.org")!) {
        source(
          "Open Food Facts",
          "Contains data from Open Food Facts, available under the Open Database License. The pictures are under CC BY-SA 3.0."
        )
      }
      Link(destination: URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")!) {
        source("Open Database License", "For Open Food Facts.")
      }
      Link(destination: URL(string: "https://creativecommons.org/licenses/by-sa/3.0/")!) {
        source("CC BY-SA 3.0", "For pictures from Open Food Facts.")
      }
      Link(destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!) {
        source("CC BY 4.0", "For Matvaretabellen.")
      }
    } header: {
      Text("Food data").foregroundStyle(.secondary)
    }
  }
  private func source(_ name: String, _ what: String) -> some View {
    HStack {
      VStack(alignment: .leading, spacing: 2) {
        Text(name)
        Text(what).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
      Spacer()
      Sign("arrow.up.right")
    }.foregroundStyle(.primary)
  }
}

extension Study {
  static let food = [
    Study(
      "Morton and others, 2018", "10.1136/bjsports-2017-097608",
      "About 1.6 g of protein for each kg gives most of what it can for muscle."),
    Study(
      "Belfield and others, 2026", "10.1016/j.ajcnut.2026.101542",
      "With overweight, more protein keeps a little more fat-free mass while losing weight."),
    Study(
      "Refalo and others, 2026", "10.1519/SSC.0000000000000888",
      "Young adults who lift kept their fat-free mass at about 1.9 g of protein for each kg while losing weight. It is an early finding."
    ),
    Study(
      "Garthe and others, 2011", "10.1123/ijsnem.21.2.97",
      "Athletes who lifted and aimed to lose 0.7 % of their weight a week gained lean mass. Those who aimed for twice that did not."
    ),
    Study(
      "Jäger and others, ISSN, 2017", "10.1186/s12970-017-0177-8",
      "1.4 to 2.0 g of protein for each kg is enough for most who train. Those who lift may need 2.3 to 3.1 g while losing weight."
    ),
    Study(
      "Ashtary-Larky and others, 2022", "10.1080/10408398.2021.1890689",
      "Those who lift lost more fat-free mass with next to no carbohydrate."),
    Study(
      "Murphy and Koehler, 2022", "10.1111/sms.14075",
      "At about 500 kcal too little a day, training no longer added lean mass. The advice is not to go over."
    ),
    Study(
      "Helms and others, 2023", "10.1186/s40798-023-00651-y",
      "Gaining faster gives more fat and little more muscle."),
    Study(
      "Mountjoy and others, IOC, 2023", "10.1136/bjsports-2023-106994",
      "Too little energy over time harms health and training."),
    Study(
      "Henselmans and others, 2026", "10.1007/s40279-025-02341-z",
      "Carbohydrate has no clear effect on how muscle grows."),
    Study(
      "Nordic Nutrition Recommendations, 2023", "10.6027/nord2023-003",
      "25 to 40 % of the energy from fat, and 25 to 35 g of fibre."),
    Study(
      "Thelle and Grønbæk, 2024", "10.29219/fnr.v68.10540",
      "For several cancers, no amount of alcohol is known to be safe."),
    Study(
      "Wang and others, 2024", "10.3390/nu16213665",
      "Creatine with lifting gives men under 50 more strength. Few women have been studied."),
    Study(
      "Ding and others, 2025", "10.1016/s2468-2667(25)00164-1",
      "For early death and several illnesses, most of the gain comes by 7 000 steps a day."),
    Study(
      "Saadeddine and others, 2026", "10.3390/ijerph23040522",
      "In weight loss programmes, about 8 500 steps a day went with keeping the weight off."),
    Study(
      "Adams and others, 2013", "10.1371/journal.pone.0082901",
      "A goal that follows what is done gave more steps than a fixed one."),
    Study(
      "EFSA, 2010", "10.2903/j.efsa.2010.1459",
      "2 litres of water a day for women and 2.5 for men, about a fifth of it from food."),
    Study(
      "ACSM, 2007", "10.1249/mss.0b013e31802ca597",
      "How much is sweated differs much from one to another."),
    Study(
      "Craven and others, 2022", "10.1007/s40279-022-01706-y",
      "Too little sleep makes the next session worse."),
    Study(
      "AASM and SRS, 2015", "10.5665/sleep.4716",
      "Adults should sleep 7 hours or more a night for their health."),
    Study(
      "Huang and others, 2020", "10.1016/j.jacc.2019.12.054",
      "A bedtime that moves a lot goes with more heart disease. It may not be the cause."),
    Study(
      "WHO, 2020", "10.1136/bjsports-2020-102955",
      "150 to 300 moderate minutes of cardio a week, or half of that hard."),
    Study(
      "ACSM, 2026", "10.1249/mss.0000000000003897",
      "Two sessions a week or more build the most strength."),
    Study(
      "Mifflin and others, 1990", "10.1093/ajcn/51.2.241",
      "How much energy the body uses at rest. No plan goes under it and what training takes."),
    Study(
      "Prado-Nóvoa and others, 2024", "10.1038/s41598-024-66767-7",
      "Formulas for energy need can miss by several hundred kcal."),
    Study(
      "National Academies, 2023", "10.17226/26818",
      "How much energy the body uses in a day, by how active one is."),
    Study(
      "Herrmann and others, 2024", "10.1016/j.jshs.2023.10.010",
      "Lifting takes about 3.5 times the energy of rest. Cardio has figures of its own."),
    Study(
      "Turicchi and others, 2020", "10.1371/journal.pone.0232152",
      "Weight goes up and down through the week, so a few weighings say little."),
    Study(
      "Burrows and others, 2019", "10.3389/fendo.2019.00850",
      "In most studies, people wrote down less food than they ate."),
    Study(
      "Winter and others, 2014", "10.3945/ajcn.113.068122",
      "From 65 years, the risk is higher with a body mass index under 23."),
  ]
}
