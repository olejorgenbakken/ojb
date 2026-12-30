import Driving

/// The keys the game knows, on a Mac and on a keyboard with an iPad. `VOCABULARY.md` says what each does.
enum Key {
  case left, right, up, down, a, d, w, m, n, r, t, tab, space, enter, delete, escape

  /// A key that is held goes on through a menu, and does all else once.
  var goesOn: Bool { [.left, .right, .up, .down].contains(self) }
}

extension Input {
  init(_ held: Set<Key>) {
    func one(_ keys: Set<Key>) -> Double { held.isDisjoint(with: keys) ? 0 : 1 }
    self.init(steer: one([.right, .d]) - one([.left, .a]), jump: one([.space, .up, .w]) == 1)
  }
}

extension Drive {
  func press(_ key: Key, isRepeat: Bool = false) {
    if isRepeat, !(menu.isShown && key.goesOn) { return }
    // On an iPad they come here too while a code is written.
    if menu.question == .code, key != .escape { return }
    switch key {
    case .m: menu.toggleSound()
    case .r: menu.askForNewRun()
    case .t: hoursAhead += 1
    case .escape: menu.goBack()
    // What is held here must not steer or jump when the track starts.
    case _ where menu.isShown: menu.press(key, isRepeat: isRepeat)
    default:
      held.insert(key)
      skipCount()
    }
    // Someone who drives with keys has no fingers on the screen. The sound and the hour are for anybody.
    if menu.isDriving, key != .m, key != .t { hands?.goOn() }
  }

  func release(_ key: Key) { held.remove(key) }
}
