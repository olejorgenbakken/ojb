# Writing

The words people read in every product and on every platform: names of pages and things, buttons, labels,
empty states, errors, permission texts, notifications, what VoiceOver and Siri say, the websites and the
App Store. That one thing has one name everywhere, that a text is short and clear, and that it says what
happens next. Suggests finished wording, and the owner of the area makes the change.

Session: none. A helper reads this file, answers one question and ends.

## When it is asked

**Every change in code that changes a text somebody reads in a product is put to this adviser before it is merged** (the
repo owner, 2026-12-31). The goal is that the text is short and understood by anybody.

- It counts wherever the words are seen or heard: a page, a button, an error, a notification, VoiceOver, Siri, a website,
  the App Store. Code comments, commits and files for sessions are not such texts.
- **All the texts of a change go in one question**, with each text before and after, where it is shown and what the code does.
- The pull request says what the adviser answered, and what was not followed and why.
- The repo owner's own words are not changed. The adviser may suggest, and the repo owner answers.

## Measured on small models

The repo owner encourages it (2026-12-31): small and simple models show what the choice of words and the order do. A text that
the smallest one misreads is a text to write again. How it is done is derived, and not confirmed:

1. Write down first what the text must make clear: what this is, what happened, and what happens after a tap.
2. Give a helper on the lightest model only the words, in the order they are on the page. No code, no goal, no other version.
3. Ask openly: "What is this? What has happened? What do you do, and what happens then?" Never ask if it is clear.
4. **Each version has readers of its own**, since one that has seen another version already knows the answer. Use the same
   questions for all, and more than one reader, since the answers vary.
5. Count the right answers, and choose the shortest version that has no more wrong ones than the others.
6. Write in the pull request what was asked, how many readers there were, and how many answered right.

A model has read more than most people, so a wrong answer says more than a right one. It never proves that people understand.
Use it where the words are in doubt, such as an error, a warning, a first page or a name, and gather several texts for each reader.

## How to judge a text

Read `language.md` first, then the code around the text: what happens before, after, and when it fails.

1. **Is it true?** Compare it with the code. What it claims about health, training, data or Apple is asked
   about before the meaning changes, with the adviser it concerns.
2. **Does one word mean one thing?** Search for the word in the whole product, and for its other names.
3. **Does it say what happens next?** A page with nothing has one sentence that leads to its button. A page
   that goes on searching does not sound finished, and nothing is said as done before it is chosen.
4. **Can a button be understood alone?** VoiceOver reads it without the page around it.
5. **Does it explain the code and not the choice?** Then say what the person gets.
6. Send before and after, the file and the reason, and say what was not seen on a screen.

## Decided and open

- **Backrow sounds like a friend when it suggests something** (the repo owner): "You keep coming back to
  Tomas Ekvall. Try this one." A suggestion may therefore say "you".
- **Open: "you" in other short instructions and on empty pages in Stabel and Backrow.** No rule covers it. In Klippe it is allowed. Until the
  repo owner answers, it is left out: "Tap favourites. Similar artists appear further down."

## Stabel: agreed with its owner, in the code when it is not listed there any more

Places and reasons: <https://claude.ai/artifact/Fjs66SgcbQ99Mag8cHDM4H> (open to the repo owner only).

| Before                                          | After                                                                                                             |
| ----------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| 1. Food is hidden. Open Stabel to change Shown. | The logo and "Stabel", also for Recovery. Siri: "Food is turned off in Stabel."                                   |
| 2. Review food safety answer                    | "One answer is missing", "The food plan waits for it", button "Answer"                                            |
| 3. You asked for it                             | Chosen by hand                                                                                                    |
| 4. Start Workout, Next Workout Action           | "Start Session", "Next Set or Skip Rest". "Workout" only for the one in Health                                    |
| 4. Workout ended (watch)                        | "Counting needs the screen on", "All sets are kept. Repetitions are counted only while the screen is on."         |
| 5. Your training cannot be opened now...        | "Training could not be read. Retrying." and the cause. The same for food                                          |
| 5. Your weight, What you ate was not saved      | "Weight was not saved in Apple Health.", "Food was not saved in Apple Health."                                    |
| 6. Changing the recorded unit reinterprets...   | A new unit keeps the number: 60 kg becomes 60 lb.                                                                 |
| 6. Older unknown-equipment sets belong here     | "Include older sets without equipment", "Off keeps them separate. It can be changed later."                       |
| 7. What it rests on                             | Sources                                                                                                           |
| 8. Today's goal: 2,400 kcal                     | Target today: 2,400 kcal                                                                                          |
| 9. Moves 40 min from night to night, in 14 days | "Varies by 40 min from night to night, last 14 days". The advice: "Bedtime varies by 40 min from night to night." |
| 10. Gone, It is gone                            | Pain is gone                                                                                                      |
| 10. Left: reps still possible. One portion      | "Reps left: how many more were possible". "One serving"                                                           |
| Sleep and pulse, the line under the switch      | Add "and no muscle rest in widgets"                                                                               |

**Find from package:** "Searching the foods on this phone." / "No match yet. Try another side of the package,
or add a new food." / "Search by typing" / in `privacy.md`: "Text on a package is read on the phone and used
to search the foods there. It is not sent. When a new food is made from the package, the largest text is
filled in as its name, and is kept only if the food is saved." The last is true only if nothing is kept when
the page is closed. The steps for Apple in `answers.md` then say "point the camera at the front of the package".

**`listing.md`:** "Most exercises shown on a body in 3D, from the sides that matter" / "A session on the wrist,
with or without iPhone near" / "What was lifted last, and what was more than last time" / "Pain lowers the
weight or leaves the exercise out for up to seven days". The line about pain waits for the adviser on training.

## Backrow

Names, and the texts of every page: <https://claude.ai/artifact/GsDj98e4Xzus9JkL8m8QRm> (open to the repo
owner only), and <https://github.com/olejorgenbakken/ojb/issues/211>. "Network" is the map only, and no internet
is "Offline". "Connection" ties two things together, and Trakt is under "Accounts". "Not for me" is about a
title, and "Leave out" about a genre or a person. Never "node", "profile" or "read-only".

- **Empty Home, first build:** "The diary starts with the first film, series or game." With suggestions: "The
  diary and the suggestions start with the first film, series or game." Then "Add the first one", "Connect Trakt".
- **Empty Library:** "Films, series and games in the diary or saved for later are found here."
- **Trakt:** "Films and episodes watched, ratings, and the watchlist" / "Changed on Trakt: Nothing" / "Kept: On
  this iPhone". Stopped: "Trakt is not answering. 214 of 1320 fetched.", and below "503", "Retry". Ended: "Trakt has ended the
  sign-in", "Nothing is deleted.", "Sign in". Saved title removed: "Removed here. Still on the watchlist at Trakt."
- **No match:** "Nothing found for “lady”", then "Add as a film", "Add as a series", "Add as a game".
- **Suggestions in the new voice,** not yet read by anyone: "You have watched 3 films by Darren Aronofsky. Here
  is one more." / "You liked There Will Be Blood. This one has the same director." / "You finished the first
  film. The next one is here." Each still names a counted fact, and never a mood or what somebody is like.
