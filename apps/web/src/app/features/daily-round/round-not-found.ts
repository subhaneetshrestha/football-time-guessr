import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Button } from '../../shared/ui/button';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-round-not-found',
  imports: [Button, RouterLink],
  template: `
    <section class="rounded-lg border-2 border-line bg-tint-orange p-6 shadow-card">
      <h2
        class="font-display text-display-m text-ink"
        i18n="heading|Round not found title@@roundNotFoundTitle"
      >
        Round not found
      </h2>
      <p
        class="font-sans text-body pt-2"
        i18n="message|Round not found explanation@@roundNotFoundMessage"
      >
        There's no past round with that number. Pick one from the archive.
      </p>
      <a
        appButton
        variant="primary"
        class="mt-4"
        routerLink="/archive"
        i18n="link|Go to the list of past rounds@@roundNotFoundLink"
      >
        Browse past rounds
      </a>
    </section>
  `,
})
export class RoundNotFound {}
