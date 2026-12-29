# To the iPhone and the watch

GitHub builds, signs and uploads. Everything here is done in a browser, on a private device. Steps 1
to 5 are done once.

## 1. Check the membership

<https://developer.apple.com/account> has to show an active Apple Developer Program membership and the
team ID `23JFSYA236`. A team ID alone does not prove a membership, which costs 99 USD a year. Join at
<https://developer.apple.com/programs/enroll/>. There is no key to make before the membership is active.
If the page shows another team ID, change it in `.github/workflows/stabel.yml`. Accept any
agreement that <https://appstoreconnect.apple.com/business> asks for.

## 2. Make the key

At <https://appstoreconnect.apple.com/access/integrations/api>, under Team Keys. The first time, the
Account Holder has to request access there.

- Choose a **Team Key**. An individual key cannot make the profiles.
- Choose the role **Admin**. A lower role cannot use Apple's distribution certificate through a team
  key.
- Download the `.p8` file. Apple gives it out once.

## 3. Give the key to GitHub

At <https://github.com/olejorgenbakken/ojb/settings/environments>, make the environment `apple`, let only
the branch `main` use it, and add three secrets to it:

| Name            | Value                                                            |
| --------------- | ---------------------------------------------------------------- |
| `ASC_KEY_ID`    | Key ID, from the row of the key                                  |
| `ASC_ISSUER_ID` | Issuer ID, from the top of the same page                         |
| `ASC_KEY_P8`    | All the text in the `.p8` file, with the `BEGIN` and `END` lines |

Then delete the file, or keep it in a password manager. It never goes in the repo, a chat or on a work
machine. Only what is merged into `main` can use the secrets. The key is revoked on the page in step 2.

## 4. Register the identifiers

At <https://github.com/olejorgenbakken/ojb/actions/workflows/stabel.yml>, choose Run workflow
and `setup`. It tries the key, and registers each identifier in the Xcode project with what it needs,
such as HealthKit. It then stops and asks for the app record, which is the next step. What it says is
in the log of the run.

If an identifier shares files with another, the run stops before that and names the group. Apple only
lets a person make a group:

1. At <https://developer.apple.com/account/resources/identifiers/list/applicationGroup>, choose +, then
   App Groups, and register the group with the name from the log.
2. At <https://developer.apple.com/account/resources/identifiers/list>, open each identifier the log
   names. Choose Configure beside App Groups, choose the group, and save.
3. Run `setup` again. It cannot see which group is chosen, so a wrong one is first found when the build is signed.

One thing is not in Apple's interface for this, so it is turned on by hand at
<https://developer.apple.com/account/resources/identifiers/list>:

1. Open `ojb.stabel`. Choose Time Sensitive Notifications under Capabilities, and save.
2. Open `ojb.stabel.watchkitapp`. Choose Time Sensitive Notifications, and save.

A build cannot be signed without the capability.

If another team has an identifier, all of them change, and the Xcode project with them.

## 5. Make the app record

At <https://appstoreconnect.apple.com/apps>, choose +, then New App. Platform is iOS, the bundle ID is
`ojb.stabel`, and the SKU can be `stabel`. The name is the one in `listing.md`. If the App
Store says it is taken, a working name will do, since it can be changed before the first release.

Run `setup` again. It says "Ready for the first upload" when nothing is missing.

Backrow uses the same membership and key. It needs steps 4 to 7 once, with the app `backrow` in Run
workflow, the bundle ID `ojb.backrow` and the SKU `backrow`. It has no capabilities to turn on.

## 6. Upload a build

At <https://github.com/olejorgenbakken/ojb/actions/workflows/stabel.yml>, choose Run workflow
and `testflight`. Apple needs some minutes after it is done before the build can be installed.

A `testflight` build has what is inside `#if OWN`, such as the questions about pain, and only people in the
team can install it. So nobody but the repo owner is in the group for Internal Testing while there is any.
Before anyone is added, expire the older builds, since a build works for 90 days. Debug has it too.

The upload stops when `notes.md` has nothing new under `Next`. The job `notes` sends it to TestFlight when Apple
has the build. Then give `Next` the number of the build as its heading, and start a new one above it. To correct
the text later, choose `notes`, which sends it again without a build.

## 7. Install it

The iPhone needs iOS 27, and the watch watchOS 27.

1. In App Store Connect, open the app, then TestFlight. Make a group under Internal Testing with
   automatic distribution, and add your own user. Builds for the team need no review.
2. Install TestFlight from the App Store on the iPhone. Accept the invitation from the email with the
   Apple Account that got it. A work account from an employer may not be allowed to test.
3. Install the app from TestFlight.
4. Install the watch app from the app's page in TestFlight on the iPhone, with the watch paired.

A build works for 90 days. Repeat step 6 for a new one, and TestFlight offers the update.

The workflow [Stabel crashes](https://github.com/olejorgenbakken/ojb/actions/workflows/stabel-crashes.yml)
is turned off, since the repo is public and so are its logs and the list it makes. **It stays off when anyone
else tests.** Before it is turned on for others, read [#191](https://github.com/olejorgenbakken/ojb/issues/191),
and either keep the list in a private place or say in `privacy.md` that it is public.

## 8. Try the widgets on a locked iPhone

The simulator does not lock its files, so only a real iPhone with a passcode shows this.

1. Add the Stabel, Training, Recovery, Food and 7 days widgets, and open the app once.
2. Lock the iPhone for an hour, then look at them before unlocking. They keep their content.
3. Look again after midnight. They say good night, and 7 days has moved on by one day.
4. Restart the iPhone, and look before the first unlock and after it.

## 9. Try the watch face

The simulator does not show whether the watch app and the watch face share the app group once signed.

1. Add the Stabel, Training and Recovery complications, and open the app on the watch once.
2. Log a set, and look at the watch face. Training shows the next set with its weight, and Recovery counts
   the muscles that are recovering. "Open Stabel to see recovery" after the app was opened means that the app group is
   wrong for `ojb.stabel.watchkitapp` or `ojb.stabel.watchkitapp.face`. Go back to
   step 4, and upload a new build.
3. Turn off Sleep and pulse under Settings on the iPhone. Recovery shows only the logo, and Training stays.
4. Take off the watch so that it locks, and look again. Restart it, and look before and after the passcode.
5. Look the next morning, before the app is opened. Training shows only the name of the session.

## Not tried yet

Build 202612281246 from `main` at `e75b26e` was signed and uploaded with `to=store` on 28 December
2026 in run 52297268788. Apple's processing has not been confirmed. Installation on a real iPhone
and paired watch, and the locked-device and watch-face checks above, have not been confirmed.
