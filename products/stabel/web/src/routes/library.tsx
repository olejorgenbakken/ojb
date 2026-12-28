import { Head } from "../head";

const BY_SA = "https://creativecommons.org/licenses/by-sa/4.0/";

export default function Library() {
  return (
    <main id="main">
      <Head
        title="Exercise library"
        description="The exercises in Stabel as open data, with their sources and licence."
      />
      <article>
        <h1>Exercise library</h1>
        <p>
          The exercise library in Stabel is available under the{" "}
          <a href={BY_SA}>
            Creative Commons Attribution-ShareAlike 4.0 International licence
          </a>{" "}
          (CC BY-SA 4.0). It can be used, changed and shared, also commercially,
          with credit to Stabel and the sources below, and under the same
          licence.
        </p>
        <p>
          <a href="/exercises.json">Exercise library as JSON</a>
        </p>

        <section aria-labelledby="sources-title">
          <h2 id="sources-title">Sources</h2>
          <ul>
            <li>
              <a href="https://wger.de">wger</a>, by its contributors, CC BY-SA.
              The author, licence and address of each exercise are in the file.
              Where no author is written, wger gives none
            </li>
            <li>
              Exercise data by <a href="https://movekit.com">MoveKit</a>,
              licensed under{" "}
              <a href="https://creativecommons.org/licenses/by/4.0/">
                CC BY 4.0
              </a>
            </li>
            <li>
              <a href="https://github.com/yuhonas/free-exercise-db">
                free-exercise-db
              </a>
              , public domain
            </li>
          </ul>
        </section>

        <section aria-labelledby="changes-title">
          <h2 id="changes-title">Changes</h2>
          <p>
            The three were merged, exercises that are the same were joined, and
            names, muscles and equipment were rewritten to one set of words.
            Movement, position, difficulty and instructions were added.
          </p>
          <p>
            The library is provided as it is, without warranty. The licence does
            not cover the app, its name, its logo or its 3D body.
          </p>
        </section>
      </article>
    </main>
  );
}
