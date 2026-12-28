import { identity } from "../identity";

export default function Privacy() {
  return (
    <main>
      <article>
        <h1>Privacy</h1>
        <p>
          {identity.appName} has no account, ads or tracking. The app&apos;s
          developer receives no app data.
        </p>

        <section aria-labelledby="device-title">
          <h2 id="device-title">On the device</h2>
          <p>
            Training, food, goals, places, equipment and food-plan details are
            stored on the device. A device backup may include these records and
            details entered by hand. Pain and the answer about pregnancy,
            breastfeeding and eating disorders are excluded from backups.
            Measurements read from Apple Health, including weight, height, birth
            date and sex, are also excluded. Details entered by hand may be
            included.
          </p>
          <p>
            Training history, sets, pain, goals, saved places and equipment
            details are exchanged between a paired iPhone and Apple Watch
            through Apple&apos;s device connection, not an account or app
            server. Food remaining for the day is sent from iPhone to Watch.
            Pending training transfers stay outside device backups until
            delivery succeeds. The devices also exchange the current set&apos;s
            weight, repetitions and chosen reps left; an Action button press can
            send the phone&apos;s chosen numbers to the watch.
          </p>
          <p>
            iPhone widgets use a separate copy of the session name and next set,
            training days, muscle rest times, saved place coordinates and food
            logged on this iPhone. Food from Health and the watch, and food
            logged before its origin was recorded, is not included. The copy is
            excluded from device backups. A Live Activity can show the exercise,
            next set and rest timer on the Lock Screen and in the Dynamic
            Island; other people may be able to see the exercise and weight
            there. HealthKit can also mirror a watch workout to iPhone, but its
            measurements are not used in the Live Activity.
          </p>
        </section>

        <section aria-labelledby="health-title">
          <h2 id="health-title">Apple Health</h2>
          <p>
            Access is optional and requested when first needed. The app works
            without it. It may read weight, height, birth date, sex, steps,
            sleep, resting pulse, heart-rate variation, other apps&apos;
            workouts, VO₂ max, heart rate during a workout, and energy, protein,
            carbohydrate, fat and fibre from food records.
          </p>
          <p>
            Finished sessions may be saved to Health as workouts with heart rate
            and energy. Food may be saved with its nutrients, and weight may be
            saved. When food, weight, or sleep and pulse is turned off under
            Shown, that data is neither requested nor read. With sleep and pulse
            off when a session starts, heart rate is not added to the workout;
            Apple Watch still measures it during the session.
          </p>
          <p>
            Health data is used to fit and show training and food. It is not
            used for ads, sold or sent to the developer. Data saved in Health
            remains there if the app is deleted and can be removed in the Health
            app.
          </p>
        </section>

        <section aria-labelledby="location-title">
          <h2 id="location-title">Location and weather</h2>
          <p>
            Location helps choose a nearby saved place and show the office in
            Recovery. The app reads it while open. With permission, the Stabel
            widget can also use location to show the next session near a saved
            place; it does not save the current location. Location stays on the
            device unless Dress for the weather is turned on. Then Apple Weather
            receives a location rounded to about 10 km when Recovery is opened.
            Weather is off by default. With Poses and clothes off under Shown,
            Recovery does not read location.
          </p>
        </section>

        <section aria-labelledby="movement-title">
          <h2 id="movement-title">Movement and camera</h2>
          <p>
            Apple Watch counts repetitions from wrist movement. The movement
            itself is not kept; the count is saved with the set.
          </p>
          <p>
            The camera reads food barcodes. No camera image is kept. A barcode
            lookup sends the code and app name to Open Food Facts; a product
            picture is fetched when its page is opened.
          </p>
        </section>

        <section aria-labelledby="photos-title">
          <h2 id="photos-title">Photos and sharing</h2>
          <p>
            Add photo uses only the picture selected. It is not kept by the app.
            A session, exercise or month picture is saved to Photos only when
            Save Image is chosen, or shared only when a recipient is chosen.
          </p>
          <p>
            A shared picture can show a session, exercise or month, sets and
            progress. It shows trained muscles when Show body is on and training
            weights only when Show weights is on. The selected photo&apos;s
            location and date are not included. Food, recovery, pulse, body
            weight, pain and place are not shared.
          </p>
        </section>

        <section aria-labelledby="sent-title">
          <h2 id="sent-title">Other services</h2>
          <ul>
            <li>
              Matvaretabellen&apos;s food table is fetched about once a month,
              only over Wi-Fi.
            </li>
            <li>
              Food-name searches happen on the device. Open Food Facts receives
              a barcode only when that code is looked up.
            </li>
            <li>
              Apple Weather receives the rounded location only when Dress for
              the weather is enabled.
            </li>
          </ul>
          <p>
            Apple Weather, Open Food Facts and Matvaretabellen see the
            device&apos;s internet address, as websites do. The app&apos;s
            developer receives no data from the app.
          </p>
        </section>

        <section aria-labelledby="choices-title">
          <h2 id="choices-title">Changing a choice</h2>
          <p>
            Access to Health, location, movement, the camera and Photos can be
            changed in Settings.
          </p>
        </section>
      </article>
    </main>
  );
}
