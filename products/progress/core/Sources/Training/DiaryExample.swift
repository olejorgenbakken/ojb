#if DEBUG
  import Foundation

  nonisolated extension Vital {
    /// Nights that never were. A day after a long one is a little stronger in `form`.
    static func nights(until now: Date) -> Vital {
      let today = Calendar.current.startOfDay(for: now)
      return Vital(
        days: (0..<120).reversed().map { ago in
          .init(
            date: Calendar.current.date(byAdding: .day, value: -ago, to: today)!,
            value: 6.7 + sin(Double(ago + 1) * 2.3) * 0.8)
        })
    }
    func form(_ date: Date) -> Double {
      let night = days.last { $0.date <= date }?.value ?? 6.7
      return 1 + (night - 6.7) * 0.02
    }
  }
  nonisolated extension Diary {
    /// Seven weeks with someone who eats after a plan and is weighed most mornings, for tests and
    /// for looking at the pages. `burning` is what is really used in a day, which the equation does
    /// not know. It is not how anyone has eaten.
    static func example(until now: Date, burning: Double = 2800) -> Diary {
      func food(
        _ id: String, _ name: String, _ kcal: Double, _ protein: Double, _ carbs: Double,
        _ fat: Double, _ fibre: Double
      ) -> Edible {
        Edible(
          id: id, name: name,
          per100: Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fibre: fibre))
      }
      let oats = food("05.004", "Oatmeal", 369, 14.1, 57.2, 6.7, 12)
      let berries = food("06.502", "Blueberries, raw", 51, 0.5, 8.7, 0.5, 3)
      let chicken = food("03.481", "Chicken fillet, fried without fat", 134, 29.1, 0, 2, 0)
      let lentils = food("06.105", "Lentils, green, cooked", 99, 7.8, 10.7, 0.8, 9)
      let quark = food("01.036", "Quark, 1 % fat", 66, 10, 4.3, 1, 0)
      let banana = food("06.525", "Banana, raw", 88, 1.1, 19.7, 0.2, 2)
      let salmon = food("04.342", "Salmon, fillet, roasted", 207, 20.6, 0, 13.8, 0)
      let potatoes = food("06.262", "Potatoes, autumn, boiled", 84, 2, 17.5, 0.1, 1.7)
      let meals: [(hour: Double, foods: [(Edible, Double)])] = [
        (7.6, [(oats, 110), (berries, 100)]), (12.2, [(chicken, 180), (lentils, 215)]),
        (15.3, [(quark, 300), (banana, 240)]), (18.5, [(salmon, 200), (potatoes, 400)]),
        (21, [(quark, 200), (berries, 150), (oats, 40)]),
      ]
      let calendar = Calendar.current
      var diary = Diary()
      diary.person = Person(
        sex: .male, birth: calendar.date(byAdding: .year, value: -38, to: now), height: 184)
      var kg = 91.6
      for ago in (0...49).reversed() {
        let day = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -ago, to: now)!)
        if ago % 5 != 3, day + 7 * 3600 <= now {
          diary.weigh(Weighing(at: day + 7 * 3600, kg: kg + sin(Double(ago * ago) * 1.3) * 0.5))
        }
        if ago == 48 { diary.chosen = diary.draft(.lose, goal: 85, .low, at: day + 8 * 3600) }
        diary.decide(.low, isWeaker: false, at: day + 9 * 3600)
        var eaten = 0.0
        for meal in meals {
          for (food, grams) in meal.foods {
            let share = 1 + sin(Double(ago) * 2.1) * 0.08
            let bite = Bite(food, (grams * share / 5).rounded() * 5, at: day + meal.hour * 3600)
            eaten += bite.nutrients.kcal
            // One day in nine is eaten, but not written down.
            if bite.at <= now, ago % 9 != 4 { diary.log(bite) }
          }
        }
        kg += (eaten - burning) / FoodPlan.perKg
      }
      diary.save(
        Dish(name: "Oats and berries", bites: meals[0].foods.map { Bite($0.0, $0.1, at: now) }))
      return diary
    }
  }
#endif
