# To the iPhone and the watch

GitHub builds, signs and uploads. Everything here is done in a browser, on a private device. Steps 1
to 5 are done once.

## 1. Check the membership

<https://developer.apple.com/account> has to show an active Apple Developer Program membership and the
team ID `23JFSYA236`. A team ID alone does not prove a membership, which costs 99 USD a year. Accept
any agreement that <https://appstoreconnect.apple.com/business> asks for.

## 2. Register the identifiers

At <https://developer.apple.com/account/resources/identifiers/add/bundleId>, choose App IDs, then App,
then Explicit. One for each row, exactly as written:

| Bundle ID                                 | Capabilities                               |
| ----------------------------------------- | ------------------------------------------ |
| `party.lmfaole.progress`                  | HealthKit and Time Sensitive Notifications |
| `party.lmfaole.progress.watchkitapp`      | HealthKit and Time Sensitive Notifications |
| `party.lmfaole.progress.watchkitapp.face` | None                                       |

The description can be anything. If an identifier is taken by another team, all three change, and the
Xcode project with them.

## 3. Make the app record

At <https://appstoreconnect.apple.com/apps>, choose +, then New App. Platform is iOS, the bundle ID is
`party.lmfaole.progress`, and the SKU can be `progress`. The name has to be free on the App Store. A
working name will do, since it can be changed before the first release.

## 4. Make the key

At <https://appstoreconnect.apple.com/access/integrations/api>, under Team Keys. The first time, the
Account Holder has to request access there.

- Choose a **Team Key**. An individual key cannot make the profiles.
- Choose the role **Admin**. A lower role cannot use Apple's distribution certificate through a team
  key.
- Download the `.p8` file. Apple gives it out once.

## 5. Give the key to GitHub

Add three secrets at <https://github.com/olejorgenbakken/ole-jorgen/settings/secrets/actions/new>:

| Name            | Value                                                            |
| --------------- | ---------------------------------------------------------------- |
| `ASC_KEY_ID`    | Key ID, from the row of the key                                  |
| `ASC_ISSUER_ID` | Issuer ID, from the top of the same page                         |
| `ASC_KEY_P8`    | All the text in the `.p8` file, with the `BEGIN` and `END` lines |

Then delete the file, or keep it in a password manager. It never goes in the repo, a chat or on a work
machine. Whoever can push a workflow to this repo can use the secrets, and that includes agents. The
key is revoked on the page in step 4.

## 6. Upload a build

At <https://github.com/olejorgenbakken/ole-jorgen/actions/workflows/progress.yml>, choose Run workflow
and `testflight`. Apple needs some minutes after it is done before the build can be installed.

## 7. Install it

The iPhone needs iOS 27, and the watch watchOS 27.

1. In App Store Connect, open the app, then TestFlight. Make a group under Internal Testing with
   automatic distribution, and add your own user. Builds for the team need no review.
2. Install TestFlight from the App Store on the iPhone. Accept the invitation from the email with the
   Apple Account that got it. A work account from an employer may not be allowed to test.
3. Install the app from TestFlight.
4. Install the watch app from the app's page in TestFlight on the iPhone, with the watch paired.

A build works for 90 days. Repeat step 6 for a new one, and TestFlight offers the update.

## Not tried yet

Without the key, none of this has been run: signing on GitHub, the upload, and installing on an
iPhone and a watch. Building on GitHub without signing has been.
