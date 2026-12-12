import { ChangeDetectionStrategy, Component, computed, input, output } from '@angular/core';
import { clamp } from '../clamp';
import { Button } from './button';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-year-slider',
  imports: [Button],
  template: `
    <div class="flex flex-col gap-3">
      <div class="flex items-end justify-between gap-4">
        <div>
          <div class="font-rounded text-label text-ink-muted">{{ label }}</div>
          <div class="font-display text-display-l text-ink-pitch" aria-live="polite">
            {{ value() }}
          </div>
        </div>
        @if (!disabled()) {
          <div class="flex gap-2">
            <button
              appButton
              size="sm"
              type="button"
              i18n-aria-label="stepper|Move the year back by one@@yearEarlier"
              aria-label="One year earlier"
              (click)="step(-1)"
            >
              −1
            </button>
            <button
              appButton
              size="sm"
              type="button"
              i18n-aria-label="stepper|Move the year forward by one@@yearLater"
              aria-label="One year later"
              (click)="step(1)"
            >
              +1
            </button>
          </div>
        }
      </div>
      <div class="relative pt-1">
        <input
          type="range"
          class="accent-pitch h-3 w-full cursor-pointer disabled:cursor-default"
          [attr.aria-label]="label"
          [min]="min()"
          [max]="max()"
          step="1"
          [value]="value()"
          [disabled]="disabled()"
          (input)="choose($event)"
        />
        @let pct = answerPercent();
        @if (pct !== null) {
          <div
            class="font-rounded text-label bg-corner-flag text-on-flag absolute -top-6 -translate-x-1/2 rounded-sm px-2 py-0.5"
            [style.left.%]="pct"
          >
            {{ answer() }}
          </div>
        }
      </div>
      <div class="font-rounded text-label text-ink-muted flex justify-between" aria-hidden="true">
        @for (tick of ticks(); track tick) {
          <span>{{ tick }}</span>
        }
      </div>
    </div>
  `,
})
export class YearSlider {
  readonly min = input.required<number>();
  readonly max = input.required<number>();
  readonly value = input.required<number>();
  readonly disabled = input(false);
  /** The correct year, shown as a marker once the guess is locked in. */
  readonly answer = input<number | null>(null);
  readonly valueChange = output<number>();

  protected readonly label = $localize`:slider label|Label of the year slider@@yearLabel:Your year`;
  protected readonly ticks = computed(() => {
    const n = 5;
    return Array.from({ length: n }, (_, i) =>
      Math.round(this.min() + ((this.max() - this.min()) * i) / (n - 1)),
    );
  });

  protected readonly answerPercent = computed(() => {
    const answer = this.answer();
    const span = this.max() - this.min();
    return answer === null || span <= 0 ? null : ((answer - this.min()) / span) * 100;
  });

  protected step(delta: number): void {
    this.emit(this.value() + delta);
  }

  protected choose(event: Event): void {
    this.emit(Number((event.target as HTMLInputElement).value));
  }

  private emit(year: number): void {
    this.valueChange.emit(clamp(year, this.min(), this.max()));
  }
}
