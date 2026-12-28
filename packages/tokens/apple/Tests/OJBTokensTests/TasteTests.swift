#if canImport(SwiftUI)
import CoreText
import SwiftUI
import Testing

@testable import OJBTokens

@MainActor @Test(arguments: ["Regular", "Medium"])
func bothWeightsResolveToInstrumentSans(face: String) {
  registerInstrumentSans
  let descriptor = CTFontDescriptorCreateWithAttributes(
    [kCTFontFamilyNameAttribute: instrumentSans, kCTFontStyleNameAttribute: face] as CFDictionary
  )
  let font = CTFontCreateWithFontDescriptor(descriptor, 17, nil)
  #expect(CTFontCopyFamilyName(font) as String == instrumentSans)
  #expect(CTFontCopyName(font, kCTFontSubFamilyNameKey) as String? == face)
}

@MainActor @Test func everyStepIsAtLeastAsLargeAsTheOneBelow() {
  let sizes = TextStep.allCases.map { systemFont($0.style).pointSize }
  #expect(sizes == sizes.sorted())
}
#endif
