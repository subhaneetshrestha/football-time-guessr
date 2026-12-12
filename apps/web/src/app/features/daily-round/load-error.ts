import { ChangeDetectionStrategy, Component, output } from '@angular/core';
import { Button } from '../../shared/ui/button';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-load-error',
  imports: [Button],
  template: `
    <section class="rounded-lg border-2 border-line bg-tint-orange p-6 shadow-card" role="alert">
      <h2
        class="font-display text-display-m text-ink"
        i18n="heading|Load failure title@@loadErrorTitle"
      >
        Off the post
      </h2>
      <p class="font-sans text-body pt-2" i18n="message|Load failure explanation@@loadErrorMessage">
        We couldn't fetch today's photos. Check the connection and have another go.
      </p>
      <button
        appButton
        variant="primary"
        class="mt-4"
        type="button"
        i18n="button|Retry loading the daily round@@retryButton"
        (click)="retry.emit()"
      >
        Try again
      </button>
    </section>
  `,
})
export class LoadError {
  readonly retry = output();
}
