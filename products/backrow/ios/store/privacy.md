# Privacy

Backrow has no account of its own, no ads and no tracking. The app sends nothing to the developer.

## Who is responsible

Ole Jørgen Bakken makes Backrow, and is responsible for what is received by e-mail and in crash reports. The address is [address]. Ole Jørgen Bakken also decides what the app sends to Trakt, but does not receive it. Trakt is responsible for what it does with it.

## What stays on the device

The library is kept on the device: titles, if they are seen and how many times, opinions, ratings, what is saved for later or taken away from there, and what is marked as not interested. An opinion is kept when a title is marked as not seen, and counts again if the title is marked as seen. Until then the title is not suggested. To delete the opinion alone, mark the title as seen and take the opinion back. "Saved for later" and "Not interested" are kept in the same way when a title is marked as seen, and return if that is undone. The year of a title, its numbers at Trakt and IMDb, and when each line was last changed are kept with it. There is no sync between devices.

What suggestions follow is kept in the library too: each director, creator, writer, cinematographer, composer, actor or other person, studio, genre, subgenre, decade, country, language, channel, series of films, place, subject, source, award, time or single title that has a like or a dislike, with its name and its number at Trakt if it has one, and the choices between lately and the whole library, and between well known and lesser known. When a like or a dislike is taken back, it is deleted.

A backup of the device includes the library. With iCloud Backup, that backup is kept by Apple.

Posters, the wide pictures on the pages of titles, and pictures of people are kept in a cache on the device, outside the backup. They stay until the system needs the room, "Delete everything" is chosen, or the app is deleted. A poster seen in the grid, a search, a suggestion or on a page that is opened is kept in the same way, also when the title is not marked. A picture of a person is kept in the same way when it has been shown, also when the person is not liked or disliked.

What Trakt answered for suggestions is kept in the same cache: which titles are alike, who made them and who is in them, their studios, genres, subgenres, countries, languages, channels and age ratings, which official lists they are in, and what is in the lists that were asked for. What Trakt answered for the filters in History is kept there too: the genres, subgenres, countries, languages and channels of seen titles. Both can include a title that is no longer liked or seen. An answer older than 30 days is deleted the next time the app is opened. When suggestions are turned off, the answers for suggestions are deleted, and those for the filters stay. "Delete everything" deletes all of it.

What Trakt answered for the pages of titles, people and groups that were opened is kept in a cache of its own on the device, also outside the backup, so that a page is there at once the next time and without a connection. It can show which pages were opened. The pages of the titles that Taste suggests are fetched and kept before they are opened. All of it stays, also when suggestions are turned off, until the system needs the room, "Delete everything" is chosen, or the app is deleted. Searches are not kept.

The limits for films and series in Screen Time are read each time the app comes to the front, so that suggestions stay within them. They are not kept and not sent. The first time there is a limit, Trakt can be asked again for lists that were kept without age ratings. It is not told why.

Where a title is set, what it is about, what it is based on, its awards and when it is set come from a file from Wikidata that is in the app and is the same for everybody. So do the official pages of studios. Nothing is sent to Wikidata.

Whether suggestions and haptics are on is also kept, and stays after "Delete everything".

## What is sent to Trakt

Trakt is a service for films and series. Posters, pictures of people, search, suggestions and the pages about titles and people come from Trakt. What Trakt says on such a page is kept in the cache of the device. There is no sign-in, and the app reads nothing from an account there. It asks Trakt directly, and Trakt gets:

- the text of a search, while it is typed. It is sent as three questions: for titles, for people, and for official lists of series of films. An address that starts with "https://" or "http://", with nothing before it, is read on the device. Any other text is sent as a search. From such an address, Trakt gets the number or the words in one from IMDb, TMDB, Trakt, Letterboxd or Wikipedia, and nothing from any other
- a question for the names of the genres and subgenres, when Search is opened or posters are chosen from
- the genre, decade and country that posters are chosen from. When no filter is chosen and suggestions are on, the app sometimes asks for a genre or a decade that much is marked in
- up to 60 questions at a time to find suggestions, without a page being opened: the numbers of films and series that are liked, lately or long ago, or seen without an opinion, of up to four that were not liked, and of unseen titles marked "More like this", to find what is like them, who made them and who is in them, their studios, genres, subgenres, countries, languages and channels and which official lists they are in, and then the directors, creators, writers, cinematographers, composers, actors, studios, genres, subgenres, decades, countries, languages, channels and lists that come out of it. A person, a studio or a series of films that is disliked is asked about too, so that the titles can be placed lower. Up to 12 of the 60 are the numbers at IMDb of titles that share a place, subject, source, award or time with titles that are liked or seen, or that have one with a like. Trakt does not get its name, but can guess it, and so an interest, from the titles. Trakt is not told about the like or the dislike. This happens when Taste is shown, usually at most once a month about each, and only when suggestions are on
- up to 100 more questions each time the network is opened, what it shows is changed, or it is tried again after an error or without a connection, only when suggestions are on: the numbers of the last 100 titles with a like or a dislike, to find who made them, who is in them, their studios, genres, subgenres, countries, languages and channels. The answers are kept with those for suggestions
- the numbers of seen films and series whose genres or subgenres are not known on the device, when the filter for genre, subgenre, country, language or channel in History is opened, and only then. It is one question for each title, at most 300 at a time, also when suggestions are off
- the number of a film or series when its poster is needed and is not on the device
- the number of a person when their picture is needed and is not on the device, and the address of the picture. This can show which people are in the library, but not whether they are liked or disliked
- the number of a film or series whose page is opened, to show what it is about, who made it and what is like it. When what is kept is more than a day old, it is asked for again
- the same about up to five titles that Taste suggests, and their wide pictures, before their pages are opened, when Taste is shown and suggestions are on
- the number of a person or an official list, and the studio, genre, subgenre, decade, country, language or channel, whose page is opened. This too is asked for again when it is more than a day old
- the numbers at IMDb of the titles on the page of a place, a subject, a source, an award or a time that is opened, 24 at a time as it is scrolled, and not of those in the library. Trakt does not get its name, but can guess it from the titles
- the internet address of the device, as every web page does
- the version of the app and the system, and the language, which the system sends with a request
- the number that Trakt has given Backrow, which is the same for everybody

These requests have no name, account or cookie in them. They still come from the same internet address, so they are not anonymous. The library is not sent as a list, and Trakt is not told why it is asked. But the filters in History can ask about every seen title, one by one, and when few titles are marked as seen, suggestions can do the same. The titles and groups asked about can show what is seen, liked and not liked. They can also suggest an interest in a subject, a place or a time.

"Suggestions" under Settings is on from the start. When it is off, Trakt is asked nothing to find suggestions, and not for a genre or decade that much is marked in. Searches, filters, the seen titles that the filters in History ask about, the pages that are opened, and the numbers of the titles and people whose pictures are fetched, are still sent. The page of a title asks what is like it, also then. The network is then not shown, and asks nothing.

This rests on a legitimate interest, article 6 (1) f of the GDPR: to show the posters, pictures of people, searches, suggestions and pages the app is for. Trakt can handle it outside the EEA.

What Trakt does with this, and for how long it is kept, is in its own privacy policy, app.trakt.tv/privacy.

## Exporting and deleting

"Export" under Settings makes a file with everything in the library, also what suggestions follow. The file has no dates. It goes only where it is saved.

"Delete everything" under Settings deletes the library, what suggestions follow, the pictures, and what Trakt answered for suggestions, for pages and for the filters in History. Deleting the app does the same. A backup from before still has what was deleted, until that backup is replaced or deleted. To have something deleted at Trakt, ask Trakt.

## Links

"Trailer" on the page of a title opens the address Trakt has for it in the browser or in the app of that service, often YouTube. "Links" on the page of a title or a person opens Letterboxd, Wikipedia, IMDb, Instagram, Trakt or an official page in the same way, and on the page of a studio its official page. Apart from Trakt, none of them is sent anything before a link is tapped. That service then sees which title, person or studio it was, and the internet address of the device.

## Crash reports and testing

Apple shows the developer crash reports and usage numbers from people who share them with app developers. From people who test through TestFlight, Apple always shares these, with the device model and any feedback, and the name and e-mail address if they were invited by e-mail.

## E-mail and rights

An e-mail to the address above is used to answer it, and is deleted within three months after the last message. Crash reports and feedback from testing are kept [time]. Apple and the e-mail provider, [provider], handle these for the developer, and can do so outside the EEA.

E-mail, crash reports and feedback from testing rest on a legitimate interest, article 6 (1) f of the GDPR: to answer the one who writes, and to find and fix faults in the app. Anyone can ask to see, correct or delete what is kept about them, or to have its use limited, and can object to the use. A complaint can be sent to Datatilsynet, the Norwegian Data Protection Authority, or to the authority in the country where one lives.

Backrow uses Trakt but is not endorsed or certified by Trakt.

Last changed 30 December 2026.
