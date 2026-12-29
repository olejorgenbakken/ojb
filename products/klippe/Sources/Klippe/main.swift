import SwiftUI

Font.register()

#if os(macOS)
  import AppKit

  if CommandLine.arguments.dropFirst().first == "--picture" {
    try savePicture(CommandLine.arguments.dropFirst(2))
    exit(0)
  }

  if CommandLine.arguments.dropFirst().first == "--menu" {
    try saveMenuPictures(CommandLine.arguments.dropFirst(2).first ?? ".")
    exit(0)
  }

#endif

KlippeApp.main()
