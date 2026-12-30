import Media

extension Lead {
  /// A genre and a subgenre have one of their own where Apple has one that fits. All others have that
  /// of their kind.
  var symbol: String {
    isGenre ? Self.symbols[number] ?? kind.symbol : kind.symbol
  }

  /// A genre or a subgenre, so its name stands beside a symbol of its own.
  var isGenre: Bool { kind == .genre || kind == .subgenre }

  /// The slugs at Trakt for each. A subgenre without a picture stands with its genre, and so does one
  /// about faith, sexuality or health. One that is in many genres is left out.
  private static let slugs = [
    // Genres, with the subgenres that look like them.
    "flame": "action action-hero movie-serial one-man-army revenge-thriller",
    "map": "adventure quest treasure-hunt swashbuckler peplum",
    "pencil.and.scribble": """
    animation anime donghua adult-animation cartoon ecchi hand-drawn-animation harem isekai iyashikei \
    josei magical-girl seinen shoujo shounen stop-motion
    """,
    "person.text.rectangle": "biography biographical-documentary documentary-portrait",
    "teddybear": "children kodomo",
    "face.smiling": """
    comedy action-comedy buddy-comedy dark-comedy farce horror-comedy mockumentary parody romcom \
    screwball-comedy sex-comedy sitcom sketch-comedy slapstick-comedy stoner-comedy teen-comedy
    """,
    "light.beacon.max": """
    crime amateur-detective british-noir buddy-cop cold-case crime-documentary crime-investigation \
    detective drug-crime film-noir gangster mafia murder-mystery neo-noir nordic-noir organized-crime \
    police-procedural serial-killer triad true-crime undercover yakuza
    """,
    "binoculars": """
    documentary docudrama essay-film health-documentary making-of observational-documentary \
    poetic-documentary political-documentary social-documentary
    """,
    "curtains.closed": """
    drama asadora boys-love-bl family-drama lakorn medical-drama melodrama political-drama \
    psychological-drama teen-drama theater-play
    """,
    "figure.2.and.child.holdinghands": "family",
    "wand.and.stars": """
    fantasy chinese-fantasy dark-fantasy high-fantasy magic magic-realism mythology sword-and-sorcery \
    teen-fantasy urban-fantasy witch
    """,
    "dice": "game-show",
    "building.columns": "history historical-documentary historical-drama historical-epic",
    "gift": "holiday christmas christmas-eve christmas-thriller holiday-horror santa-claus",
    "house": "home-and-garden",
    "eyes": """
    horror body-horror cannibal cosmic-horror folk-horror found-footage ghost-story gothic-horror \
    halloween haunted-house haunting horror-anthology monster nightmare occult paranormal possession \
    psychological-horror sci-fi-horror slasher supernatural-horror survival-horror teen-horror vampire \
    zombie
    """,
    "music.mic": "musical jukebox-musical musical-comedy opera singing-competition",
    "guitars": "music concert-film music-competition music-documentary",
    "magnifyingglass": "mystery",
    "newspaper":
      "news investigative-journalism journalism news-satire political-humor political-satire",
    "person.3": "reality beauty-contest dating-show makeover reality-competition reality-show",
    "heart": """
    romance dark-romance erotic-thriller forbidden-love friends-to-lovers gay-romance \
    historical-romance interspecies-romance marriage-of-convenience reverse-harem rivals-to-lovers \
    romantic-drama romantic-fantasy second-chance-romance slow-burn-romance strangers-to-lovers \
    teen-romance tragic-love workplace-romance yuri
    """,
    "atom": """
    science-fiction alien-invasion cyberpunk cyborg giant-robot kaiju mecha real-robot space-opera \
    super-robot
    """,
    "timer": "short",
    "sportscourt": "sporting-event sports sports-documentary sports-drama",
    "bolt.shield": """
    superhero anti-hero henshin-heroes metal-hero super-sentai superhero-team tokusatsu vigilante
    """,
    "waveform.path.ecg": """
    suspense thriller comedy-thriller home-invasion political-thriller psychological-thriller
    """,
    "bubble.left.and.bubble.right": "talk-show celebrity-interview",
    "flag.2.crossed": "war combat military war-documentary",
    "hat.widebrim": "western neo-western singing-cowboy spaghetti-western",
    "tv": "mini-series soap soap-opera special-interest telenovela",
    // Subgenres with a picture of their own.
    "american.football": "american-football",
    "arrow.3.trianglepath": "environmental-documentary",
    "banknote": "heist",
    "baseball": "baseball",
    "basketball": "basketball",
    "birthday.cake": "baking-competition",
    "briefcase": "workplace workplace-comedy",
    "clock.arrow.circlepath": "time-travel",
    "cpu": "artificial-intelligence-a-i",
    "crown": "fairy-tale",
    "cube": "computer-animation",
    "eye": "stalker",
    "figure.boxing": "boxing",
    "figure.martial.arts": "martial-arts jidaigeki kung-fu samurai wuxia",
    "figure.snowboarding": "extreme-sports",
    "flask": "science-documentary",
    "frying.pan": "cooking-show cooking-competition",
    "gearshape.2": "steampunk",
    "graduationcap": "school-life",
    "hammer": "home-renovation",
    "laurel.leading.laurel.trailing": "awards-show",
    "leaf": "nature-documentary",
    "lizard": "dinosaur",
    "lock": "prison women-s-prison",
    "mic": "stand-up-comedy",
    "moon.stars": "space-travel",
    "moonphase.full.moon": "werewolf",
    "mountain.2": "mountaineering",
    "paintpalette": "art-documentary",
    "pawprint": "animal-documentary animal-attack wildlife-documentary",
    "questionmark.bubble": "quiz-show",
    "road.lanes": "road-movie road-trip",
    "scope": "assassin",
    "soccerball": "football-soccer",
    "speaker.slash": "silent-cinema",
    "star": "talent-show",
    "suitcase": "travel-documentary travelogue",
    "sunglasses": "spy spy-thriller",
    "tent": "survival survival-show",
    "terminal": "hacker",
    "ticket": "show-business",
    "tornado": "disaster",
  ]

  private static let symbols = Dictionary(
    uniqueKeysWithValues: slugs.flatMap { symbol, slugs in
      slugs.split(separator: " ").map { (String($0), symbol) }
    })
}
