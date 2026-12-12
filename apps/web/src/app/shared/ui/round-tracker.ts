import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

type DotStatus = 'done' | 'current' | 'todo';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-round-tracker',
  template: `
    <ol
      class="flex items-center gap-2"
      i18n-aria-label="round list|Accessible name of the round tracker@@roundsLabel"
      aria-label="Rounds"
    >
      @for (dot of dots(); track dot.number) {
        <li
          class="font-rounded text-label flex size-7 items-center justify-center rounded-pill border-2"
          [class]="dot.classes"
          [attr.aria-label]="dot.label"
          [attr.aria-current]="dot.ariaCurrent"
        >
          {{ dot.mark }}
        </li>
      }
    </ol>
  `,
})
export class RoundTracker {
  /** Number of rounds. */
  readonly total = input.required<number>();
  /** Zero-based index of the round being played. Equal to total once all are played. */
  readonly current = input.required<number>();

  protected readonly dots = computed(() =>
    Array.from({ length: this.total() }, (_, i) => {
      const status: DotStatus =
        i < this.current() ? 'done' : i === this.current() ? 'current' : 'todo';
      return {
        number: i + 1,
        mark: status === 'done' ? '✓' : i + 1,
        ariaCurrent: status === 'current' ? 'step' : null,
        label: {
          done: $localize`:round dot|Accessible name of a played round@@roundPlayed:Round ${i + 1}:number:: played`,
          current: $localize`:round dot|Accessible name of the current round@@roundCurrent:Round ${i + 1}:number:: now playing`,
          todo: $localize`:round dot|Accessible name of an upcoming round@@roundTodo:Round ${i + 1}:number:: to play`,
        }[status],
        classes: {
          done: 'border-chalk bg-chalk text-ink-pitch',
          current: 'border-scoreboard bg-yellow-card text-on-yellow',
          todo: 'border-dashed border-chalk text-on-pitch',
        }[status],
      };
    }),
  );
}
