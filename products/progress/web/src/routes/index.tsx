import { Title } from "@solidjs/meta";

import { identity } from "../identity";

export default function Home() {
  return (
    <main data-direction-preview>
      <Title>{`${identity.appName} | Strength training`}</Title>
      <template
        data-direction-contract
        innerHTML={`<!--
THESIS: Stabel connects strength training, food and recovery in one plan.
OWN-WORLD: Stabel yellow frames real app screens, movement and an asymmetric feature grid.
STORY: Show a plan shaped by training, Watch counting, recovery, food and useful details.
FIRST VIEWPORT: The main statement shares space with the Today screen.
FORM: Full-bleed feature stories lead into an Apple-inspired bento grid; clipped screenshots and concise copy; seed 3e805bfc.
-->`}
      />
      <section data-hero aria-labelledby="hero-title">
        <article>
          <div>
            <h1 id="hero-title">Muscle is built between sessions, too.</h1>
            <p>Training, food and recovery. One plan.</p>
            <p data-note>Every change has a reason. Undo any.</p>
            <a href="#watch-count">See how a set is counted</a>
          </div>
          <picture>
            <source
              media="(prefers-color-scheme: dark)"
              srcset="/screenshots/iphone-today-dark.avif"
              type="image/avif"
            />
            <img
              src="/screenshots/iphone-today.avif"
              alt={`${identity.appName} Today screen with a planned workout and recovery summary.`}
              width="1206"
              height="2622"
              fetchpriority="high"
            />
          </picture>
        </article>
      </section>
      <section
        data-feature-story
        data-set-story
        aria-labelledby="set-story-title"
      >
        <article>
          <div>
            <h2 id="set-story-title">Every set has context.</h2>
            <p>
              See what you lifted last time. Set effort, then confirm the set.
            </p>
          </div>
          <div data-device-frame>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-training-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-training.avif"
                alt="Workout set with weight and repetition controls in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </div>
        </article>
      </section>
      <section
        data-feature-story
        data-watch-story
        id="watch-count"
        aria-labelledby="watch-title"
      >
        <article>
          <div>
            <h2 id="watch-title">Your session, on your wrist.</h2>
            <p>
              Train on Watch. Open today&apos;s plan from a face widget; correct
              reps with the Digital Crown.
            </p>
            <p data-note>Wrist motion drives rep counting.</p>
          </div>
          <img
            src="/screenshots/watch-training.png"
            alt="Stabel counting repetitions during an Apple Watch workout."
            width="416"
            height="496"
            loading="lazy"
          />
        </article>
      </section>
      <section
        data-highlights
        id="highlights"
        aria-labelledby="highlights-title"
      >
        <h2 id="highlights-title">Highlights</h2>
        <div data-bento>
          <article data-machine>
            <h3>History for each machine</h3>
            <p>A new machine starts from a cautious estimate.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-machine-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-machine.avif"
                alt="Incline machine chest press exercise page in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-movement>
            <h3>Technique in 3D</h3>
            <p>Rotate through the angles that matter.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-technique-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-technique.avif"
                alt="Barbell bench press exercise page in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-recovery>
            <h3>Recovery, muscle by muscle</h3>
            <p>See rest estimates and easier weeks.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-recovery-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-recovery.avif"
                alt="Stabel Recovery screen with muscle rest estimates."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-food>
            <h3>Food belongs in the plan</h3>
            <p>Search or scan. Track vitamins and minerals.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-food-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-food.avif"
                alt="Logged meal with calories and nutrients in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-pain>
            <h3>Pain changes the plan</h3>
            <p>Lower the load or skip that lift for a week.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-pain-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-pain.avif"
                alt="Pain options open over Stabel Today."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-focus>
            <h3>Train for a clear goal</h3>
            <p>Choose size, strength or power. Add flexibility when it fits.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-goal-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-goal.avif"
                alt="Training goal options in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-health>
            <h3>Health, by choice</h3>
            <p>Weight, sleep and pulse can come from Apple Health.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-health-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-health.avif"
                alt="Optional Apple Health data choices in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
          <article data-equipment>
            <h3>Use the kit you have</h3>
            <p>Plans fit home, hotel or gym equipment.</p>
            <picture>
              <source
                media="(prefers-color-scheme: dark)"
                srcset="/screenshots/iphone-equipment-dark.avif"
                type="image/avif"
              />
              <img
                src="/screenshots/iphone-equipment.avif"
                alt="Equipment options for a training place in Stabel."
                width="1206"
                height="2622"
                loading="lazy"
              />
            </picture>
          </article>
        </div>
      </section>
      <section data-close aria-labelledby="close-title">
        <article>
          <h2 id="close-title">Free. No account. No ads. No tracking.</h2>
          <p>Apple Health is optional.</p>
          <p>Screens use example data. Stabel is not yet in the App Store.</p>
        </article>
      </section>
    </main>
  );
}
