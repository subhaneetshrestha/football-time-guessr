import { ChangeDetectionStrategy, Component } from '@angular/core';

/** The dimmed stadium behind the page once the time is up. */
@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-lights-out',
  host: {
    class: 'pointer-events-none fixed inset-0 -z-10 motion-safe:animate-lights-out',
    'aria-hidden': 'true',
  },
  template: `
    <div
      class="absolute inset-0 bg-[color-mix(in_oklch,var(--scoreboard)_35%,var(--surface))]"
    ></div>
    <div
      class="absolute inset-0 bg-[radial-gradient(ellipse_at_center,transparent_45%,color-mix(in_oklch,var(--scoreboard)_55%,transparent)_100%)]"
    ></div>
  `,
})
export class LightsOut {}
