# Game Center in Klippe

A proposal to choose from. Nothing is built, pushed or made in App Store Connect. Apple's pages were read 2026-12-29. The places are drawn in `board-game-center.png`.

## Recommendation: medium

1. **The game's own achievements, shown by Game Center too.** They are still found, told and listed by the game.
2. **A daily run.** The same code for everybody, one try, and one leaderboard that starts again each day.
3. **A challenge on that leaderboard.** Apple's own window invites a friend, and it takes no code beyond sending the score.

The daily run is the reason to open the game tomorrow, and the only one here that is not a chore: it is new each day, and nothing is lost by skipping it. The game already has what makes it fair, since a code gives the same tracks and the same things for sale.

**It goes against an earlier note.** `UPGRADES.md` leaves out "daily runs, a mission list" as chores. That was chosen on the owner's behalf. This proposal keeps the reason, with no row of days, no reward and no reminder, but the owner decides.

|                 | Small                                      | **Medium**                                                                      | Large                                                                 |
| --------------- | ------------------------------------------ | ------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| What            | Sign in, achievements, one row in settings | Small, daily run, one leaderboard, one challenge, "Play" from Apple's Games app | Medium, a board for endless, a weekly run, runs moved between devices |
| Code, a guess   | 90 lines                                   | 300 lines with tests                                                            | 500 lines or more                                                     |
| New files       | `GameCenter.swift`, `Klippe.entitlements`  | The same two                                                                    | Two or three more                                                     |
| Pictures        | 17                                         | 20                                                                              | 25 or so                                                              |
| Locked for ever | 17 IDs and points                          | And 3 IDs                                                                       | And 4 to 8 IDs                                                        |
| Gives           | A place to see what is found               | A reason to come back, and something to share                                   | Little more for much more to keep right                               |

If only one thing is made, the daily run without Game Center is worth more than small. It works offline and for those who are signed out, and the leaderboard can come later.

## Two things found on the way

**The dust devil cannot be found in the game today.** It needs the canyon, clear weather, midday and luck. The first track is always the canyon and is made without luck on purpose. The canyon never comes back later: 0 of 16 950 later tracks. The cause is `nextPlaces` in `Sources/Driving/Run.swift`, line 343, in `main` since 95def5b0. A place gets fewer tickets the longer ago it was visited, which is the opposite of the comment above it, and the first place gets none.
With `$0` instead of `places.count - 1 - $0`, in a copy, the canyon was 239 of 1 604 later tracks and the dust devil came on 67, always at midday. It changes the tracks a code gives. **Fix it before the first release, and before that achievement is made at Apple.** The repo's tests were not run on the change.

**The same code is not the same run at different hours.** The hour is the real one where the player is. With the same driver and code, the result after three tracks differed with the hour in 32 of 200 runs. A daily run must have an hour of its own.

Also, the achievements unlock nothing today. The design says "an achievement gives nothing yet", so the brief is ahead of the game there.

## What Game Center has now

The newest entry in [GameKit updates](https://developer.apple.com/documentation/updates/gamekit) is from June 2025, and [the games guide for WWDC26](https://developer.apple.com/wwdc26/guides/games/) has nothing newer for Game Center.

| Feature                                                                                                       | What it is                                                                                                                                            | For Klippe                                                      |
| ------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------- |
| [Achievements](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-achievements/) | At most 100, 100 points each and 1000 in all. Can be hidden, or earned more than once. Each needs a picture of 1024 × 1024 and texts before and after | Yes                                                             |
| [Leaderboards](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-leaderboards/) | Classic, or recurring from 5 minutes to 30 days. At most 100, or 500 in sets                                                                          | One, recurring                                                  |
| [Challenges](https://developer.apple.com/videos/play/wwdc2025/214/)                                           | From iOS and macOS 26. Built on a leaderboard, at most 16 players. On a recurring board it ends when the board does, and can allow only one try       | One                                                             |
| [Activities](https://developer.apple.com/videos/play/wwdc2025/214/)                                           | A link from the Games app to a place in the game. Can have a party code                                                                               | One, without a party code                                       |
| Party codes                                                                                                   | Two parts of 2 to 6 signs with a dash, for playing at the same time                                                                                   | No. The game's own code is shared already, and has another form |
| Apple Games app                                                                                               | Shows friends' scores, challenges and what is played. Tells a friend when a score is beaten                                                           | Comes by itself                                                 |
| [Access point](https://developer.apple.com/design/human-interface-guidelines/game-center)                     | Apple's round button in a corner. The same window can be opened from the game's own button                                                            | The window yes, the button no. The corners are taken            |
| Friends                                                                                                       | Reading the list needs a question to the player. Apple's own window shows friends without it                                                          | Do not read the list                                            |
| Multiplayer, voice                                                                                            | Real time and turns                                                                                                                                   | No                                                              |
| Saved games                                                                                                   | Needs iCloud Drive, and the game must sort out conflicts                                                                                              | No. iCloud itself when a run is to move                         |

**Differs by device.** Challenges and the new window are listed for iPhone, iPad and Mac. Apple TV has a full-screen dashboard, and there is no TV version of Klippe. The Mac version in TestFlight is the iPad build, and no page was found that says whether Apple's window works in one. `swift run KlippeMac` has no signature, so it has no Game Center.

**On the way out.** `GKGameCenterViewController` since 26, the old challenges, `GKScore`, `GKNotificationBanner`, `GKGameSession` and `GKVoiceChat`. None is needed.

## The daily run

|                    | Proposed                                                                                     |
| ------------------ | -------------------------------------------------------------------------------------------- |
| Code               | Made from the date in UTC, so nothing is fetched and it works offline                        |
| Changes            | At midnight UTC, with the leaderboard. That is 01:00 in Norway in winter and 02:00 in summer |
| Hour               | Midday on every track, unless the track has a way into another hour, as today                |
| Tracks             | Eight. No endless                                                                            |
| Tries              | One a day                                                                                    |
| Place on the phone | Its own, so the run under way is kept                                                        |
| Things for sale    | The same for all. If achievements unlock parts later, they do not count here                 |
| After midnight     | It can be finished, and is not sent                                                          |

One try is calm: there is nothing to grind, and the day is done in about ten minutes. It also makes luck matter less, since nobody learns the tracks first. The cost is that one bad fall ends the day. An ordinary run is always there. Two devices, or a reinstall, give another try, and that is not worth stopping.

A change to the tracks or prices makes two versions give two different runs on the same day. A challenge can ask for a minimum version, but a leaderboard cannot. Such a change is best gathered in few updates.

### The score

**All nuts that the finished tracks paid**, added together, also those that are spent. Whole number, highest first, sent once when the run ends, also when the last part is lost. It is not what is left in the purse, or buying would cost points.

Played by the test driver at three levels, 30 codes with 16 runs each, with today's rules. These are not people.

| Length       | A good driver beats a middling one | Ties      | A good driver takes |
| ------------ | ---------------------------------- | --------- | ------------------- |
| 1 track      | 59 %                               | 34 %      | 1 min               |
| 3 tracks     | 63 %                               | 5 %       | 3 min               |
| **8 tracks** | **91 %**                           | under 1 % | 9 min               |

A tie counts as half. Time is worse: when both finish eight tracks, the good driver is faster in 59 %. So a daily track of one minute, which fits [Apple's advice of 1 to 5 minutes for a challenge](https://developer.apple.com/design/human-interface-guidelines/game-center), would mostly measure luck. The run is saved between tracks, so ten minutes can be two bus rides.

### At Apple

|             | ID                             | Settings                                                                          |
| ----------- | ------------------------------ | --------------------------------------------------------------------------------- |
| Leaderboard | `ojb.klippe.leaderboard.daily` | "Daily Run". Recurring, one day, from 00:00 UTC. Integer, high to low, best score |
| Challenge   | `ojb.klippe.challenge.daily`   | "Daily Run". On that board, not repeatable                                        |
| Activity    | `ojb.klippe.activity.daily`    | "Daily Run". No party code. "Play" opens the daily run                            |

**No upper limit for the score at first.** Apple deletes what is outside it for ever, and the new upgrades change what is possible.

**Challenging a friend with a code** stays as it is, with Share. A friend without Game Center can do it too.

## Achievements

17: the ten there are, and seven new. All new ones use what `Game` or `Run` knows, and none depends on a part that may be removed. Shares are of 300 runs each by a middling and a good test driver, at a random hour.

| ID after `ojb.klippe.achievement.` | Name           | How                                    | Points  | Middling | Good  |
| ---------------------------------- | -------------- | -------------------------------------- | ------- | -------- | ----- |
| `thunder`                          | Thunder        | Rain and wind                          | 10      | 34 %     | 62 %  |
| `blizzard`                         | Blizzard       | Rain and wind among the peaks          | 20      | 10 %     | 25 %  |
| `mudrain`                          | Mud Rain       | Rain and dust                          | 20      | 8 %      | 17 %  |
| `duststorm`                        | Dust Storm     | Dust and wind                          | 20      | 7 %      | 15 %  |
| `fogsea`                           | Fog Sea        | Peaks, night or morning                | 20      | 12 %     | 26 %  |
| `rainbow`                          | Rainbow        | Rain in the forest, morning or evening | 20      | 9 %      | 24 %  |
| `mirage`                           | Mirage         | Desert at midday                       | 30      | 8 %      | 15 %  |
| `ice`                              | Ice            | Forest or canyon in the morning        | 30      | 5 %      | 13 %  |
| `dustdevil`                        | Dust Devil     | Canyon at midday                       | 30      | **0**    | **0** |
| `skipstone`                        | Skipping Stone | Skip over a platform                   | 50      | 0        | 0     |
| `downhill` new                     | Downhill       | Finish eight tracks                    | 50      | 11 %     | 94 %  |
| `tourist` new                      | Tourist        | All six places in one run              | 30      | 17 %     | 85 %  |
| `hardway` new                      | The Hard Way   | Drive a hard way to its end            | 30      | 16 %     | 41 %  |
| `escape` new                       | Escape         | Find an escape                         | 30      | 14 %     | 25 %  |
| `wreck` new                        | Wreck          | Finish a track with one part left      | 30      | 18 %     | 8 %   |
| `flawless` new                     | Flawless       | Finish track 8 without a fall          | 50      | 5 %      | 66 %  |
| `twelve` new                       | Twelve         | Finish twelve tracks in one run        | 80      | 4 %      | 86 %  |
|                                    |                | **Sum**                                | **550** |          |       |

- **450 points are left** for what comes later, since given points cannot be taken back.
- The ten are hidden, as the game only counts what is not found. The seven are open, so that there is something to aim for.
- `skipstone` was never earned, but the test driver does not try to. A person must have done it before it is locked.
- Wreck is the only one that comes more often to a weaker driver. Keep it.
- **None for days in a row, hours or number of runs.**
- The names are plain words, proposed here. New ones go in `VOCABULARY.md` first. They were not checked against other games.
- What is already found is sent once after the first sign-in. Sending the same again does nothing.
- One message, not two. Apple shows a banner by itself. It is turned off, and the game's own line is kept, because it is there also without Game Center.

## When it is not there

| The player                | What happens                                                                                                      |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Is signed out, or says no | The game is the same, with the daily run and its own list. "Leaderboards" and the row in settings are not shown   |
| Is offline                | The same. Apple says Game Center keeps and sends scores itself. **Which day a late score lands on was not found** |
| Is a child                | Apple and Screen Time decide what is shown. The game sends no text, and asks for no friends                       |
| Has a managed device      | As signed out                                                                                                     |

Apple wants the game to ask Game Center at launch. The system may then show its own sign-in, and the game shows it only on the front page, never over the road. It never waits for an answer and never asks again. Forum posts, seen only as search summaries, say that iOS 26 gave no answer after Cancel.

## Cheating

Scores come from the phone and can be faked. A code and a recording of the thumbs could prove a score, because the game runs in fixed steps of 1/120 s. That needs a server that plays it again, and there is none. Such a check on the phone proves nothing.

Worth doing: nothing in code. App Store Connect shows the top 100, where [a score can be removed or a player blocked](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-scores-and-players/). Friends compare with friends, and the board is empty again tomorrow.

## What it takes

**In the repo**

| Where                                               | What                                                                                     | Lines, a guess |
| --------------------------------------------------- | ---------------------------------------------------------------------------------------- | -------------- |
| `Sources/Klippe/GameCenter.swift`, new, only on iOS | Sign in, send, open the window, answer "Play"                                            | 90             |
| `ios/App/Klippe.entitlements`, new                  | `com.apple.developer.game-center`                                                        | 8              |
| `ios/Klippe.xcodeproj`                              | Points to it, for both configurations                                                    | 2              |
| `scripts/register-stabel.mjs`                       | `"com.apple.developer.game-center": "GAME_CENTER"`. **It stops at one it does not know** | 1              |
| `Run.swift`                                         | Nuts paid in all, the code of a day, no endless                                          | 40             |
| `Weather.swift`, `Drive.swift`                      | Seven achievements, a second saved run, a fixed hour                                     | 70             |
| `Menu.swift`                                        | Three places, on the pages the UI expert is drawing                                      | 40             |
| Tests                                               | Score, date to code, old saved runs still open                                           | 50             |
| `VOCABULARY.md`, `store/`                           | New words, listing, notes                                                                |                |

The three questions for the two new files:

- **`GameCenter.swift`.** Without it nothing reaches Game Center, and those who want to compare notice. GameKit does the windows, friends, queue and invitations. The smallest is one file that sends and opens, with no list or screen of its own.
- **`Klippe.entitlements`.** Without it GameKit refuses the app. Nothing there does it, since the project has no such file. The smallest is one key.

**In App Store Connect.** By hand, from Xcode with a GameKit file, or with [the API](https://developer.apple.com/documentation/appstoreconnectapi/game-center). The sessions have no Xcode. For 20 things once, by hand is least code. The key for the API is a matter for `adviser-security`.

**Pictures.** 17 of 1024 × 1024 for achievements, one for the leaderboard, and one each of 3840 × 2160 for the challenge and the activity. English only, as the game is.

**Signing and time.** The App ID needs Game Center turned on, and the next profile has it. GameKit is part of the system, so the app hardly grows. Xcode Cloud should take the same time. Neither was tried.

**Testing.** TestFlight uses [the same servers as the App Store](https://developer.apple.com/help/app-store-connect/configure-game-center/overview-of-testing-game-center/), so friends of a tester can see scores and achievements before release. Test scores can be deleted from a leaderboard. Xcode has a tool that sends nothing, but it needs a Mac and a device.

**Review.** The first achievements and leaderboard go in with a version of the app. Later ones can go alone.

## What cannot be undone

|                          | After release                                                  |
| ------------------------ | -------------------------------------------------------------- |
| Any ID                   | Never changed or used again                                    |
| An achievement           | Cannot be deleted, only archived. **Its points cannot change** |
| A leaderboard            | Cannot be deleted, only archived                               |
| Game Center in a version | Cannot be turned off in it, only in the next                   |
| Leaderboard sets         | When one is used, every board must be in one                   |
| **Can change**           | Names, texts, pictures, order                                  |

## Privacy, age and law

- **What is sent:** that an achievement is earned, and one number a day. To Apple, tied to the player's Game Center account. Nothing to us, and no code, place or hour.
- **What Apple does with it:** its pages were blocked from here. Search summaries say it keeps games played, when, with whom, scores and friends, and that nickname, picture and scores can be seen by others.
- **App Store privacy answers:** Apple says [the developer does not answer for what Apple collects](https://developer.apple.com/app-store/app-privacy-details/), only for what the developer collects from Apple's services. App Store Connect does show nicknames and scores of the top 100. "No data collected" may hold, but someone must say so. If not, it is Gameplay Content and User ID.
- **Listing:** "played without a network" and "no account" stay true. One line is added: with Game Center, scores and achievements go to Apple. The privacy policy, which has no address yet, says the same.
- **Age rating:** Apple counts ["events that allow users to compete with one another for rankings"](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/) as contests. Infrequent contests are 4+, and **frequent are 13+**. Whether a daily leaderboard is frequent was not found. This could be the largest cost of the daily run.
- **Norway and the EU:** the age for a child's own consent is 13 in Norway. The government proposed 15 on 7 July 2025, and its status was not found.

## Left out, and why

- **Days in a row, reminders, badges, rewards for coming back.** They turn a calm game into a duty.
- **Multiplayer, voice, reading friends.** A server's worth of work, and more questions to the player.
- **A list of scores in the game.** Apple's window does it.
- **A board for endless, fastest run or longest jump.** Codes differ, so a lucky one could be found, shared and repeated.
- **A board for all nuts ever.** It measures hours. Apple says the same.
- **Apple's floating button, party codes, saved games, sets.** See the table above.
- **A weekly run.** One thing to come back to is enough.

## Order

1. Fix the dust devil. The new upgrades, front page and end page come first, since they change scores and places.
2. The daily run without Game Center. Try it for a week, and see that the score feels fair.
3. The questions to legal and `app-store`, above all the age rating.
4. Capability, sign-in and achievements in TestFlight. Read IDs and points once more.
5. Leaderboard, challenge and "Play".
6. Submit with a version, after a yes from the owner.

## Not verified

- Nothing was tried on a device, in Xcode or in App Store Connect.
- `www.apple.com` and `support.apple.com` were blocked, and Apple's forums sit behind a browser check. What is from them is from search summaries.
- Apple's help differs from itself on whether a repeatable challenge needs a recurring board. The one here is not repeatable, so it does not matter.
- All shares and scores are from the test driver with today's rules. The new upgrades change them, and people drive otherwise.
- Line counts are guesses.

## Decided on 2026-12-30

- The owner chose achievements, a daily run (eight tracks, one try) with one daily leaderboard, and Apple's challenges on it.
- Age rating answered honestly: contests, frequent, 13+.
- The page of achievements is the game's own, a wall of signs, filled from Game Center.
- Recurring leaderboard of one day, restarts daily, start in UTC. Challenge not repeatable. The game itself holds to one try.
- Never fetch or keep scores or player IDs, and never show IDs. Say that scores go to Apple before the first is sent. Short rules in the app, with "Apple is not a sponsor".
- A privacy page and links to it are needed. "No account" and "played without a network" in `listing.md` need new words.
- Not mainly for children, and not in the Kids category. No prizes, no paid tries.
- Coordination gets the list of IDs, points and the hour of the daily change, and asks the owner, before anything is created at Apple.
- Built after the new upgrades and the front and end pages. Entitlement: olejorgenbakken/ojb#414.
