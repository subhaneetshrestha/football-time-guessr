import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';
import { clamp } from '../clamp';
import { LatLng } from '../geo';

const MAP_WIDTH = 1000;
const MAP_HEIGHT = 500;
const KEY_STEP_DEGREES = 5;
const STRIPE_COUNT = 20;
const STRIPE_WIDTH = MAP_WIDTH / STRIPE_COUNT;
/** The mown-grass bands, alternating shade; each overlaps its neighbour by half a unit to hide seams. */
const STRIPES = Array.from({ length: STRIPE_COUNT }, (_, i) => ({
  x: i * STRIPE_WIDTH,
  width: STRIPE_WIDTH + 0.5,
  fill: i % 2 ? 'var(--pitch-stripe-b)' : 'var(--pitch-stripe-a)',
}));

/** Equirectangular: x spans longitude -180..180, y spans latitude 90..-90. */
export function project(point: LatLng): { x: number; y: number } {
  return {
    x: ((point.lng + 180) / 360) * MAP_WIDTH,
    y: ((90 - point.lat) / 180) * MAP_HEIGHT,
  };
}

/** Converts a pointer position inside `rect` to a coordinate, or null when it falls outside. */
export function pointToLatLng(
  clientX: number,
  clientY: number,
  rect: { left: number; top: number; width: number; height: number },
): LatLng | null {
  if (rect.width <= 0 || rect.height <= 0) return null;
  const fx = (clientX - rect.left) / rect.width;
  const fy = (clientY - rect.top) / rect.height;
  if (fx < 0 || fx > 1 || fy < 0 || fy > 1) return null;
  return { lat: 90 - fy * 180, lng: fx * 360 - 180 };
}

/** SVG transform that stands a marker on `point`, drawn at `scale`. */
const place = (point: { x: number; y: number } | null, scale: number) =>
  point && `translate(${point.x},${point.y}) scale(${scale})`;

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-pitch-map',
  template: `
    <div
      class="focus-visible:outline-focus relative overflow-hidden rounded-lg border-4 border-chalk bg-pitch shadow-[0_5px_0_var(--pitch-deep)] outline-offset-4 focus-visible:outline-[3px]"
      [class.cursor-crosshair]="!locked()"
      role="application"
      [attr.aria-label]="label()"
      [attr.tabindex]="locked() ? null : 0"
      (keydown)="onKey($event)"
    >
      <svg
        class="block aspect-2/1 w-full touch-manipulation"
        [attr.viewBox]="viewBox"
        aria-hidden="true"
        (click)="onClick($event)"
      >
        @for (stripe of stripes; track stripe.x) {
          <rect
            [attr.x]="stripe.x"
            y="0"
            [attr.width]="stripe.width"
            [attr.height]="height"
            [attr.fill]="stripe.fill"
          />
        }
        <g fill="none" stroke="var(--chalk)" stroke-width="3" stroke-linecap="round">
          <path d="M500 0V500M0 150H80V350H0M1000 150H920V350H1000" />
          <circle cx="500" cy="250" r="60" />
        </g>
        @if (line(); as l) {
          <line
            [attr.x1]="l.x1"
            [attr.y1]="l.y1"
            [attr.x2]="l.x2"
            [attr.y2]="l.y2"
            stroke="var(--chalk)"
            stroke-width="3"
            stroke-dasharray="2 8"
            stroke-linecap="round"
          />
        }
        @if (answerPoint(); as a) {
          <g [attr.transform]="answerTransform()" data-marker="answer">
            <ellipse rx="6" ry="2.5" fill="var(--scoreboard)" opacity="0.5" />
            <path d="M0 0V-38" stroke="var(--chalk)" stroke-width="3" stroke-linecap="round" />
            <path
              d="M1.5 -38H24L17 -30.5L24 -23H1.5Z"
              fill="var(--corner-flag)"
              stroke="var(--scoreboard)"
              stroke-width="1.8"
              stroke-linejoin="round"
            />
          </g>
        }
        @if (guessPoint(); as g) {
          <g [attr.transform]="guessTransform()" data-marker="guess">
            <path
              d="M0 0L-7 -14A15 15 0 1 1 7 -14Z"
              fill="var(--yellow-card)"
              stroke="var(--scoreboard)"
              stroke-width="2.5"
              stroke-linejoin="round"
            />
            <circle
              cy="-26"
              r="8"
              fill="var(--chalk)"
              stroke="var(--scoreboard)"
              stroke-width="1.5"
            />
          </g>
        }
      </svg>
      <p
        class="font-rounded text-label bg-yellow-card text-on-yellow absolute bottom-3 left-3 -rotate-2 rounded-sm px-2 py-1"
      >
        {{ hint }}
      </p>
    </div>
  `,
})
export class PitchMap {
  readonly guess = input<LatLng | null>(null);
  readonly answer = input<LatLng | null>(null);
  /** Locked maps ignore clicks and keys (the result view). */
  readonly locked = input(false);
  readonly guessed = output<LatLng>();

  protected readonly hint = $localize`:map hint|Sticker on the placeholder map@@mapHint:Practice pitch: the real map is on its way`;
  protected readonly viewBox = `0 0 ${MAP_WIDTH} ${MAP_HEIGHT}`;
  protected readonly height = MAP_HEIGHT;
  protected readonly stripes = STRIPES;
  protected readonly guessPoint = computed(() => {
    const guess = this.guess();
    return guess ? project(guess) : null;
  });
  protected readonly answerPoint = computed(() => {
    const answer = this.answer();
    return answer ? project(answer) : null;
  });
  /** The dashed line from the guess to the answer, once both are on the map. */
  protected readonly line = computed(() => {
    const guess = this.guessPoint();
    const answer = this.answerPoint();
    return guess && answer ? { x1: guess.x, y1: guess.y, x2: answer.x, y2: answer.y } : null;
  });
  protected readonly guessTransform = computed(() => place(this.guessPoint(), 1.2));
  protected readonly answerTransform = computed(() => place(this.answerPoint(), 1.4));
  protected readonly label = computed(() =>
    this.locked()
      ? $localize`:map label|Accessible name of the locked map@@mapLockedLabel:World map showing your pin and the answer`
      : $localize`:map label|Accessible name of the interactive map@@mapGuessLabel:World map. Click or tap to drop your pin, or use the arrow keys.`,
  );

  protected onClick(event: MouseEvent): void {
    if (this.locked()) return;
    const svg = event.currentTarget as SVGElement;
    const point = pointToLatLng(event.clientX, event.clientY, svg.getBoundingClientRect());
    if (point) this.guessed.emit(point);
  }

  protected onKey(event: KeyboardEvent): void {
    if (this.locked()) return;
    const delta = {
      ArrowUp: { lat: KEY_STEP_DEGREES, lng: 0 },
      ArrowDown: { lat: -KEY_STEP_DEGREES, lng: 0 },
      ArrowLeft: { lat: 0, lng: -KEY_STEP_DEGREES },
      ArrowRight: { lat: 0, lng: KEY_STEP_DEGREES },
    }[event.key];
    if (!delta) return;
    event.preventDefault();
    const from = this.guess() ?? { lat: 0, lng: 0 };
    this.guessed.emit({
      lat: clamp(from.lat + delta.lat, -90, 90),
      lng: clamp(from.lng + delta.lng, -180, 180),
    });
  }
}
