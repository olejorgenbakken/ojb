import SwiftUI

/// What the wanted length takes away or adds, session by session.
struct FittingRows: View {
  var aim: Aim, minutes: Int, longest: Int
  var body: some View {
    let changes = Store.shared.log.fittings(aim, in: Library.shared.byID, now: .now)
    if !changes.isEmpty || longest > minutes {
      Section {
        ForEach(changes) { FittingRow(fitting: $0) }
      } header: {
        Head("slider.horizontal.3", "To fit \(minutes) min")
      } footer: {
        if longest > minutes {
          Text("\(longest) min is as short as it gets. Less would be too little for the goal.")
        } else if longest <= minutes - 10 {
          Text("More sets than this give little.")
        }
      }
    }
  }
}

private struct FittingRow: View {
  var fitting: Fitting
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(fitting.name).fontWeight(.medium)
        Spacer()
        Step(from: "\(fitting.from)", to: "\(fitting.to) min").fontWeight(.medium)
      }
      ForEach(fitting.parts) { part in
        HStack(spacing: 10) {
          Image(systemName: symbol(part)).foregroundStyle(
            part.to > part.from ? Color.go : .secondary)
          Text(Library.name(part.id)).foregroundStyle(part.to == 0 ? .secondary : .primary)
            .strikethrough(part.to == 0)
          Spacer()
          if part.to == 0 {
            Text("Left out").foregroundStyle(.secondary)
          } else {
            Step(from: "\(part.from)", to: "\(part.to) sets")
          }
        }.font(.sans(15, .subheadline)).accessibilityElement(children: .combine)
      }
    }.padding(.vertical, 4)
  }
  private func symbol(_ part: Fitting.Part) -> String {
    part.to == 0
      ? "xmark.circle.fill" : part.to < part.from ? "minus.circle.fill" : "plus.circle.fill"
  }

  private struct Step: View {
    var from: String, to: String
    var body: some View {
      HStack(spacing: 4) {
        Text(from).foregroundStyle(.secondary)
        Image(systemName: "arrow.right").imageScale(.small).foregroundStyle(.secondary)
        Text(to)
      }.monospacedDigit().accessibilityElement(children: .ignore)
        .accessibilityLabel("From \(from) to \(to)")
    }
  }
}
