import SwiftUI

/// What a plan takes away and adds, session by session.
struct FittingRows: View {
  var changes: [Fitting]
  var body: some View {
    if !changes.isEmpty {
      Section {
        ForEach(changes) { FittingRow(fitting: $0) }
      } header: {
        Head("slider.horizontal.3", "What changes")
      }
    }
  }
}

private struct FittingRow: View {
  var fitting: Fitting
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        VStack(alignment: .leading, spacing: 1) {
          if fitting.was != fitting.name {
            Text(fitting.was).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              .strikethrough()
          }
          Text(fitting.name).fontWeight(.medium)
        }
        Spacer()
        Step(from: "\(fitting.from)", to: "\(fitting.to) min").fontWeight(.medium)
      }
      ForEach(fitting.parts) { part in
        HStack(spacing: 10) {
          Image(systemName: symbol(part)).foregroundStyle(
            part.to > part.from ? Color.brandText : .secondary)
          Text(Library.name(part.id)).foregroundStyle(part.to == 0 ? .secondary : .primary)
            .strikethrough(part.to == 0)
          Spacer()
          if part.to == 0 {
            Text("Left out").foregroundStyle(.secondary)
          } else if part.from == 0 {
            Text("\(part.to) sets").monospacedDigit()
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
