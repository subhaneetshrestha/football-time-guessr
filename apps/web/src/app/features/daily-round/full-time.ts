import { ChangeDetectionStrategy, Component, input } from '@angular/core';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-full-time',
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
    </section>
  `,
})
export class FullTime {
  readonly total = input.required<number>();
  readonly date = input.required<string>();
}
