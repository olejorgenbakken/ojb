/// What has a name on a sign and in the menus. It is the only place that decides how a name is written: one capital first, and
/// never more.
public protocol Named {
  var title: String { get }
}

extension Named where Self: RawRepresentable, RawValue == String {
  public var title: String { rawValue.asName }
}

extension String {
  /// What is saved and what makes a code stay in lower case.
  var asName: String { prefix(1).uppercased() + dropFirst() }
}
