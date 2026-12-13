import { ChangeDetectionStrategy, Component, input } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Button } from '../../shared/ui/button';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-full-time',
  imports: [Button, RouterLink],
  template: `
    <section class="rounded-lg border-2 border-line bg-tint-lime p-8 text-center shadow-card">
      <h2
        class="font-display text-display-l text-ink-pitch"
        i18n="heading|End of the round@@fullTimeTitle"
      >
        Full time
      </h2>
      <p class="font-sans text-body pt-2" i18n="message|End of the round summary@@fullTimeMessage">
        That's all {{ total() }} photos for {{ date() }}. Come back tomorrow for a fresh round.
      </p>
      <div class="flex flex-wrap justify-center gap-4 pt-6">
        <a
          appButton
          variant="primary"
          routerLink="/archive"
          i18n="link|Go to the list of past rounds@@playPastRoundsLink"
        >
          Play past rounds
        </a>
        @if (archived()) {
          <a appButton routerLink="/daily-round" i18n="link|Go to today's round@@todaysRoundLink">
            Today's round
          </a>
        }
      </div>
    </section>
  `,
})
export class FullTime {
  readonly total = input.required<number>();
  readonly date = input.required<string>();
  /** The round is a past one, so today's round is worth offering too. */
  readonly archived = input(false);
}
