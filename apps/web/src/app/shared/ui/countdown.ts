import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';
import { clamp } from '../clamp';

const RADIUS = 26;
const CIRCUMFERENCE = 2 * Math.PI * RADIUS;
/** At or below this many seconds the timer starts to thump. */
const URGENT_SECONDS = 10;

/**
 * Timer colour for the share of time left (1 = full, 0 = out): pitch green at full, corner-flag
 * orange at half, red-card red at zero, blended continuously in between.
 */
export function countdownColor(share: number): string {
  const s = clamp(share, 0, 1);
  return s >= 0.5
    ? `color-mix(in oklch, var(--pitch) ${((s - 0.5) * 200).toFixed(1)}%, var(--corner-flag))`
    : `color-mix(in oklch, var(--corner-flag) ${(s * 200).toFixed(1)}%, var(--red-card))`;
}

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-countdown',
  template: `
    <div
      class="relative grid size-16 shrink-0 place-items-center"
      [class]="urgent() ? 'motion-safe:animate-thump' : ''"
      role="timer"
      [attr.aria-label]="label()"
    >
      @if (urgent()) {
        <span
          class="motion-safe:animate-thump absolute -inset-3 rounded-pill bg-[radial-gradient(circle,var(--red-card)_0%,color-mix(in_oklch,var(--red-card)_35%,transparent)_45%,transparent_70%)] opacity-60"
          aria-hidden="true"
        ></span>
      }
      <svg class="absolute inset-0 -rotate-90" viewBox="0 0 64 64" aria-hidden="true">
        <circle cx="32" cy="32" [attr.r]="radius" fill="var(--surface-raised)" />
        <circle
          cx="32"
          cy="32"
          [attr.r]="radius"
          fill="none"
          stroke="var(--line)"
          stroke-width="6"
        />
        <circle
          class="transition-[stroke-dashoffset] duration-250 ease-linear"
          cx="32"
          cy="32"
          [attr.r]="radius"
          fill="none"
          stroke-width="6"
          stroke-linecap="round"
          [attr.stroke]="color()"
          [attr.stroke-dasharray]="circumference"
          [attr.stroke-dashoffset]="offset()"
        />
      </svg>
      <span
        class="font-rounded text-title relative tabular-nums"
        [style.color]="color()"
        aria-hidden="true"
        >{{ seconds() }}</span
      >
    </div>
  `,
})
export class Countdown {
  /** Milliseconds left. */
  readonly remaining = input.required<number>();
  /** Milliseconds the countdown started from. */
  readonly total = input.required<number>();

  protected readonly radius = RADIUS;
  protected readonly circumference = CIRCUMFERENCE;
  protected readonly share = computed(() => Math.max(0, this.remaining()) / this.total());
  protected readonly seconds = computed(() => Math.ceil(Math.max(0, this.remaining()) / 1000));
  protected readonly urgent = computed(() => this.seconds() <= URGENT_SECONDS);
  protected readonly color = computed(() => countdownColor(this.share()));
  protected readonly offset = computed(() => CIRCUMFERENCE * (1 - this.share()));
  protected readonly label = computed(
    () =>
      $localize`:timer|Accessible countdown for the current guess@@timerLabel:${this.seconds()}:seconds: seconds left`,
  );
}
