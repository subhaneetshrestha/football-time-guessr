import { formatNumber } from '@angular/common';
import {
  ChangeDetectionStrategy,
  Component,
  LOCALE_ID,
  computed,
  inject,
  input,
  output,
} from '@angular/core';
import { Button } from '../../shared/ui/button';
import { Photo } from './daily-round.model';
import { PhotoScore } from './score';

/** The answer to a settled photo, with the way on to the next one. */
@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-reveal-panel',
  imports: [Button],
  template: `
    <section
      class="relative rounded-lg border-2 border-line bg-tint-orange p-6 shadow-card"
      aria-labelledby="answer-heading"
    >
      @if (timedOut()) {
        <span
          class="absolute -top-6 right-6 h-16 w-12 rotate-6 rounded-sm bg-red-card shadow-[0_4px_0_var(--red-card-edge)] motion-safe:animate-card-drop"
          aria-hidden="true"
        ></span>
        <h2
          id="answer-heading"
          class="font-display text-display-m text-red-card"
          i18n="heading|Reveal panel title when the timer ran out@@timeUpTitle"
        >
          Time's up
        </h2>
        <p
          class="font-sans text-body-s text-ink-muted"
          role="alert"
          i18n="message|Under the time's-up title@@timeUpMessage"
        >
          The whistle went before you locked in. Here's where and when it was.
        </p>
      } @else {
        <h2
          id="answer-heading"
          class="font-display text-display-m text-ink"
          i18n="heading|Reveal panel title@@answerTitle"
        >
          The answer
        </h2>
      }
      <p
        class="font-rounded text-title pt-2"
        i18n="answer|Year and venue of the photo@@answerYearVenue"
      >
        {{ photo().year }} at {{ photo().location.name }}
      </p>
      <p class="font-sans text-body pt-1">{{ photo().title }}</p>
      <p class="font-sans text-body-s text-ink-muted pt-1">{{ photo().description }}</p>
      <dl class="font-sans text-body-s mt-4 grid max-w-sm grid-cols-[1fr_auto] gap-x-6 gap-y-1">
        <dt i18n="score label|Distance between the pin and the venue@@scoreDistance">Distance</dt>
        <dd class="text-right">
          @if (distance(); as km) {
            <span i18n="score value|Distance in kilometres@@scoreDistanceValue">{{ km }} km</span>
          } @else {
            <span i18n="score value|Shown when the player placed no pin@@scoreNoPin">No pin</span>
          }
        </dd>
        <dt i18n="score label|Years between the guess and the photo@@scoreYearGap">Year gap</dt>
        <dd class="text-right" i18n="score value|Years off, singular and plural@@scoreYearGapValue">
          {score().yearGap, plural, =0 {Exact year} =1 {1 year} other {{{ score().yearGap }} years}}
        </dd>
        <dt i18n="score label|Points for the pin@@scoreLocationPoints">Location points</dt>
        <dd class="text-right">{{ score().locationPoints }}</dd>
        <dt i18n="score label|Points for the year@@scoreYearPoints">Year points</dt>
        <dd class="text-right">{{ score().yearPoints }}</dd>
      </dl>
      <p class="font-rounded text-title pt-3" i18n="score|Points for this photo@@scorePhotoTotal">
        {{ score().points }} points
      </p>
      <p
        class="font-sans text-body-s text-ink-muted"
        i18n="score|Points so far in the round@@scoreRoundTotal"
      >
        Round total: {{ roundPoints() }}
      </p>
      <button
        appButton
        variant="primary"
        size="lg"
        class="mt-4"
        type="button"
        (click)="next.emit()"
      >
        {{ nextLabel() }}
      </button>
    </section>
  `,
})
export class RevealPanel {
  readonly photo = input.required<Photo>();
  readonly timedOut = input.required<boolean>();
  readonly score = input.required<PhotoScore>();
  /** Points so far in the round, this photo included. */
  readonly roundPoints = input.required<number>();
  readonly nextLabel = input.required<string>();
  readonly next = output();

  private readonly locale = inject(LOCALE_ID);
  /** The distance in kilometres, with a decimal under 10 km; null when there was no pin. */
  protected readonly distance = computed(() => {
    const km = this.score().distanceKm;
    return km === null ? null : formatNumber(km, this.locale, km < 10 ? '1.1-1' : '1.0-0');
  });
}
