import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';
import { Button } from '../../shared/ui/button';
import { Photo } from './daily-round.model';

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
  readonly nextLabel = input.required<string>();
  readonly next = output();
}
