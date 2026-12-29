#if OWN
  import SwiftUI

  /// On Today: how it is since last time, and what the answer did.
  struct PainFollowUp: View {
    private let store = Store.shared
    @State private var asking: Pain?
    @State private var warning: Pain?
    @Environment(\.dynamicTypeSize) private var size
    var body: some View {
      let asked = store.painToAsk
      let note = store.pained?.isFromSet == true ? nil : store.pained?.note
      let worse = store.log.hurting.first {
        $0.answers?.isWorse == true && $0.answers?.isWarned != true
          && ($0.level != .strong || $0.answers?.warning?.isTrue == nil)
      }
      if asked != nil || note != nil || worse != nil {
        Section {
          if let note {
            VStack(alignment: .leading, spacing: 4) {
              if let title = note.title { Text(title).font(.sans(20, .title3, bold: true)) }
              Text(note.text).fixedSize(horizontal: false, vertical: true)
              Button("Undo", systemImage: "arrow.uturn.backward") {
                withAnimation { store.undoPain() }
              }.buttonStyle(.bordered).tint(.primary).padding(.top, 6)
            }.listRowSeparator(.hidden)
          } else if let worse {
            Text("Exercises that use \(worse.place) are left out.").listRowSeparator(.hidden)
          }
          if let again = worse ?? same {
            // The signs come first, and lead on to the exercises.
            if again.answers?.warning?.isTrue == nil {
              Button("Is any of this true?") { warning = again }
            } else {
              Button("Which of these hurt?") { asking = again }
            }
          }
          if let asked { question(asked) }
        } footer: {
          PainNote()
        }
        .sheet(item: $asking) { pain in NavigationStack { PainWhich(pain: pain) } }
        .sheet(item: $warning) { pain in
          NavigationStack { PainWarning(pain: pain) { warning = nil } }
        }
      }
    }
    /// The one Same was just said about.
    private var same: Pain? {
      guard let pained = store.pained, pained.note?.title == PainAnswers.Since.How.same.name else {
        return nil
      }
      return store.log.hurting.first {
        $0.key == pained.pain.key && $0.answers?.isWarned != true && $0.level != .strong
      }
    }
    private func question(_ pain: Pain) -> some View {
      VStack(alignment: .leading, spacing: 12) {
        Text("\(pain.name) since last time?").font(.sans(20, .title3, bold: true))
          .fixedSize(horizontal: false, vertical: true)
        LazyVGrid(
          columns: Array(repeating: GridItem(spacing: 8), count: size.isAccessibilitySize ? 1 : 2),
          spacing: 8
        ) {
          answer("Gone") { store.gone(pain) }
          ForEach(PainAnswers.Since.How.allCases, id: \.self) { how in
            answer(how.name) { store.answer(pain, how) }
          }
        }
      }.listRowSeparator(.hidden)
    }
    private func answer(_ name: String, _ tell: @escaping () -> Void) -> some View {
      Button {
        withAnimation { tell() }
      } label: {
        Text(name).fontWeight(.medium).frame(maxWidth: .infinity, minHeight: 36)
      }.buttonStyle(.bordered).tint(.primary)
    }
  }
  extension Pain: Identifiable {
    var id: String { key }
  }

  /// The warning signs, asked for every new pain. Only that one was true is kept, never which.
  struct PainWarning: View {
    var pain: Pain, close: () -> Void
    private let store = Store.shared
    @State private var isTrue = false
    @State private var isNone = false
    init(pain: Pain, close: @escaping () -> Void) {
      (self.pain, self.close) = (pain, close)
    }
    var body: some View {
      List {
        Section {
          if isTrue {
            Text("Stop training.").font(.sans(22, .title2, bold: true)).listRowSeparator(.hidden)
            Text(PainWords.stop)
          } else {
            Text("Is any of this true?").font(.sans(22, .title2, bold: true))
              .listRowSeparator(.hidden)
            PainSigns(part: pain.part).listRowSeparator(.hidden)
            Answers {
              Button {
                store.answer(pain, isWarned: true)
                withAnimation { isTrue = true }
              } label: {
                Text("Yes").frame(maxWidth: .infinity)
              }
              Button {
                store.answer(pain, isWarned: false)
                if pain.level == .strong || store.lifts(using: pain).isEmpty {
                  close()
                } else {
                  isNone = true
                }
              } label: {
                Text("None of these").frame(maxWidth: .infinity)
              }
            }.buttonStyle(.bordered).tint(.primary)
          }
        } footer: {
          PainNote()
        }
      }
      .navigationTitle(pain.name).navigationBarTitleDisplayMode(.inline)
      .navigationDestination(isPresented: $isNone) { PainWhich(pain: pain, close: close) }
      .toolbar {
        if isTrue {
          ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) { close() } }
        }
      }
    }
  }

  /// Which exercises that use the place hurt. What is not answered stays as careful as it was.
  struct PainWhich: View {
    var pain: Pain
    var close: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    private let store = Store.shared
    @State private var picks: [String: Bool] = [:]
    @State private var lifts: [Lift] = []
    init(pain: Pain, close: (() -> Void)? = nil) {
      (self.pain, self.close) = (pain, close)
    }
    /// As it is told now, since the warning signs were answered after the page was opened.
    private var now: Pain { store.log.hurting.first { $0.key == pain.key } ?? pain }
    private func effect(_ lift: Lift) -> Pain.Effect {
      if let hurts = picks[lift.id] { return hurts ? .out : .lighter }
      return now.effect(on: lift)
    }
    var body: some View {
      List {
        Section {
          ForEach(lifts, id: \.id) { row($0) }
        } header: {
          Head("bandage.fill", "Which of these hurt?")
        } footer: {
          PainNote()
        }
      }
      .navigationTitle(pain.name).navigationBarTitleDisplayMode(.inline)
      .safeAreaInset(edge: .bottom) {
        VStack(spacing: 8) {
          let stay = lifts.count { effect($0) != .out }
          Text("\(stay) of \(lifts.count) exercises stay in the sessions")
            .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          Button {
            save()
          } label: {
            Text("Done").frame(maxWidth: .infinity)
          }.mainButton(.glassProminent).controlSize(.large)
          if picks.isEmpty {
            Button("Skip") { leave() }.tint(.primary).frame(minHeight: 44)
          }
        }.padding(.horizontal, 20).padding(.vertical, 10).background(.bar)
      }
      .onAppear {
        guard lifts.isEmpty else { return }
        lifts = store.lifts(using: pain)
        for (id, said) in now.answers?.lifts ?? [:] where said.how != .nothing {
          picks[id] = said.how == .hurts
        }
      }
    }
    private func row(_ lift: Lift) -> some View {
      VStack(alignment: .leading, spacing: 10) {
        Ends {
          HStack(spacing: 14) {
            ExercisePicture(lift, 44)
            Text(lift.name).fixedSize(horizontal: false, vertical: true)
          }
        } end: {
          let effect = effect(lift)
          Text(
            effect == .out
              ? "Left out" : effect == .none ? "As usual" : lift.isPlain ? "Lighter" : "90%"
          ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
        Answers {
          choice("Hurts", lift, true)
          choice("Does not hurt", lift, false)
        }
      }.accessibilityElement(children: .contain)
    }
    private func choice(_ name: String, _ lift: Lift, _ hurts: Bool) -> some View {
      let isOn = picks[lift.id] == hurts
      return Button {
        picks[lift.id] = isOn ? nil : hurts
      } label: {
        // A tick, so that it does not take a colour to see which is chosen.
        HStack(spacing: 6) {
          if isOn { Image(systemName: "checkmark") }
          Text(name)
        }.frame(maxWidth: .infinity)
      }.buttonStyle(.bordered).tint(.primary).controlSize(.regular)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityLabel("\(name), \(lift.name)")
    }
    private func save() {
      let old = now.answers
      var told: [String: PainAnswers.Said.How] = [:]
      for lift in lifts {
        let was = old?.lifts[lift.id]?.how
        guard let hurts = picks[lift.id] else {
          // It was taken back.
          if let was, was != .nothing { told[lift.id] = .nothing }
          continue
        }
        // One that is unchanged keeps what was found in a session, but not after Worse.
        let isSame = was.map { $0 != .nothing && ($0 == .hurts) == hurts } ?? false
        if !isSame || old?.isWorse == true { told[lift.id] = hurts ? .hurts : .kept }
      }
      if !told.isEmpty { withAnimation { store.answer(now, told) } }
      leave()
    }
    private func leave() {
      if let close { close() } else { dismiss() }
    }
  }

  /// In the rest after a set of an exercise that is lighter for a pain, and what the answer did.
  struct PainInSet: View {
    private let store = Store.shared
    var body: some View {
      if let lift = store.liftToAsk {
        VStack(spacing: 10) {
          Text("Did it hurt?").font(.sans(20, .title3, bold: true))
          Answers {
            Button {
              withAnimation { store.answer(lift, didHurt: false) }
            } label: {
              Text("No").frame(maxWidth: .infinity)
            }
            Button {
              withAnimation { store.answer(lift, didHurt: true) }
            } label: {
              Text("Yes").frame(maxWidth: .infinity)
            }
          }.buttonStyle(.bordered).tint(.primary)
          PainNote()
        }.accessibilityElement(children: .contain).padding(.bottom, 12)
      } else if store.pained?.isFromSet == true, let note = store.pained?.note {
        Undoable(what: note.text) { store.undoPain() }.padding(.bottom, 12)
      }
    }
  }
#endif
