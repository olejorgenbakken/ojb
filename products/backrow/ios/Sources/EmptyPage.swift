import Media
import SwiftUI

/// What Taste and History show while they have nothing: why, and the way on.
struct EmptyPage: View {
  @Environment(Model.self) private var model
  let sentence: String

  var body: some View {
    Group {
      if let reason = model.couldNotOpen {
        ContentUnavailableView {
          Text("What is saved could not be opened.").font(.body)
        } description: {
          Text(reason).foregroundStyle(Color.grey)
        } actions: {
          MainButton("Retry") {
            Task {
              await model.open()
              model.takeOver()
            }
          }
        }
      } else if model.isOpen {
        nothing
      } else {
        // The title and the tasks of the page need a view to be on.
        Color.clear
      }
    }
  }

  private var nothing: some View {
    ContentUnavailableView {
      Text(sentence).font(.body)
    } actions: {
      MainButton("Add titles") { model.showChoices() }
    }
  }
}
