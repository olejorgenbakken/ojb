import { identity } from "../identity";

export default function Privacy() {
  return (
    <main>
      <article>
        <h1>Privacy</h1>
        <p>
          {identity.appName} has no account, no ads and no tracking. The
          developer receives nothing.
        </p>

        <section aria-labelledby="device-title">
          <h2 id="device-title">What stays on the device</h2>
          <p>
            What is logged is kept on the iPhone and the Apple Watch: sessions,
            pain, the goal, places, food, body weight, and the height, birth
            date and sex in the food plan. A backup of the device includes it,
            but not weights, sleep, steps or pulse read from Health. Deleting
            the app deletes it.
          </p>
          <p>
            What is chosen to be shown is sent between the iPhone and the Apple
            Watch, so they show the same. What is left to eat today is sent from
            the iPhone to the Apple Watch.
          </p>
        </section>

        <section aria-labelledby="health-title">
          <h2 id="health-title">Health</h2>
          <p>
            Each kind of data is asked for when it is first needed, and each can
            be refused. The app works without it.
          </p>
          <ul>
            <li>
              Read: weight, height, birth date, sex, steps, sleep, resting
              pulse, heart rate variation, heart rate, energy burned in a
              workout, and the energy, protein, carbohydrate, fat and fibre that
              was eaten
            </li>
            <li>
              Saved: finished sessions as workouts with heart rate and energy,
              what was eaten with its vitamins and minerals, and weight
            </li>
          </ul>
          <p>
            When food, weight, or sleep and pulse is turned off under Shown, it
            is neither asked for nor read. The watch still measures heart rate
            during a session.
          </p>
          <p>
            It is used to fit the training and the food, and to show it. It is
            never used for ads, never sold, and never sent to anyone. What is
            saved in Health stays there when the app is deleted, and can be
            removed in the Health app.
          </p>
        </section>

        <section aria-labelledby="location-title">
          <h2 id="location-title">Location</h2>
          <p>
            The location is used to choose the place that is near, if a place is
            saved with one. It stays on the device.
          </p>
        </section>

        <section aria-labelledby="movement-title">
          <h2 id="movement-title">Movement</h2>
          <p>
            The watch counts repetitions from how the wrist moves. The movement
            itself is not kept. The count is kept with the set.
          </p>
        </section>

        <section aria-labelledby="camera-title">
          <h2 id="camera-title">Camera</h2>
          <p>The camera reads the barcode on food. No picture is kept.</p>
        </section>

        <section aria-labelledby="sent-title">
          <h2 id="sent-title">What is sent</h2>
          <ul>
            <li>
              A barcode that is looked up is sent to Open Food Facts, with the
              name of the app and without anything about who asks. A picture of
              the product is fetched from there when its page is opened
            </li>
            <li>
              The food table is fetched from Matvaretabellen, by the Norwegian
              Food Safety Authority, about once a month and only over Wi-Fi
            </li>
          </ul>
          <p>Searching for food by name happens on the device.</p>
          <p>
            Both see the internet address of the device, as every web page does.
          </p>
        </section>

        <section aria-labelledby="choices-title">
          <h2 id="choices-title">Changing a choice</h2>
          <p>
            Access to Health, location, movement and the camera is changed in
            Settings.
          </p>
        </section>
      </article>
    </main>
  );
}
