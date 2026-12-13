import { httpResource } from '@angular/common/http';
import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';
import { RouterLink } from '@angular/router';
import { API_BASE_URL } from '../../core/api-base-url';
import { PlayedRounds } from '../../core/played-rounds';
import { formatRoundDate } from '../../shared/round-date';
import { Button } from '../../shared/ui/button';
import { parseArchive } from './archive.model';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-archive',
  imports: [Button, RouterLink],
  template: `
    <header class="bg-pitch text-on-pitch">
      <div
        class="mx-auto flex max-w-5xl flex-wrap items-center justify-between gap-4 px-4 py-6 md:px-6"
      >
        <h1 class="font-display text-display-m">
          <span i18n="app name|Game name in the page header@@appName">Football Time Guessr</span>
          <span
            class="font-rounded text-label ml-2 inline-block -rotate-3 rounded-sm bg-yellow-card px-2 py-1 text-on-yellow"
            i18n="badge|Sticker next to the game name on the archive page@@archiveBadge"
          >
            Past rounds
          </span>
        </h1>
        <a
          appButton
          size="sm"
          routerLink="/daily-round"
          i18n="link|Go to today's round@@todaysRoundLink"
        >
          Today's round
        </a>
      </div>
    </header>

    <main class="mx-auto flex max-w-5xl flex-col gap-6 px-4 py-8 md:px-6">
      @if (archive.error()) {
        <section
          class="rounded-lg border-2 border-line bg-tint-orange p-6 shadow-card"
          role="alert"
        >
          <h2
            class="font-display text-display-m text-ink"
            i18n="heading|Archive load failure title@@archiveErrorTitle"
          >
            Off the post
          </h2>
          <p
            class="font-sans text-body pt-2"
            i18n="message|Archive load failure explanation@@archiveErrorMessage"
          >
            We couldn't fetch the past rounds. Check the connection and have another go.
          </p>
          <button
            appButton
            variant="primary"
            class="mt-4"
            type="button"
            i18n="button|Retry loading the archive@@archiveRetryButton"
            (click)="archive.reload()"
          >
            Try again
          </button>
        </section>
      } @else if (rounds(); as list) {
        @if (list.length === 0) {
          <section class="rounded-lg border-2 border-line bg-tint-lime p-6 shadow-card">
            <p
              class="font-sans text-body"
              i18n="message|Shown when no round is over yet@@archiveEmpty"
            >
              No past rounds yet. The archive starts once round #1 is over.
            </p>
            <a
              appButton
              variant="primary"
              class="mt-4"
              routerLink="/daily-round"
              i18n="link|Go to today's round@@todaysRoundLink"
            >
              Today's round
            </a>
          </section>
        } @else {
          <ul class="flex flex-col gap-3">
            @for (round of list; track round.number) {
              <li>
                <a
                  class="font-sans text-body flex items-center justify-between gap-4 rounded-lg border-2 border-line bg-surface-raised p-4 shadow-card hover:bg-tint-lime"
                  [routerLink]="['/archive', round.number]"
                >
                  <span>#{{ round.number }} · {{ round.label }}</span>
                  @if (round.played) {
                    <span
                      class="font-rounded text-label text-ink-pitch"
                      i18n="marker|Round already finished@@playedMarker"
                    >
                      ✓ Played
                    </span>
                  }
                </a>
              </li>
            }
          </ul>
        }
      } @else {
        <p
          class="font-display text-display-m text-ink-pitch"
          role="status"
          i18n="status|Shown while the archive loads@@archiveLoadingStatus"
        >
          Fetching the fixtures…
        </p>
      }
    </main>
  `,
})
export class ArchivePage {
  private readonly baseUrl = inject(API_BASE_URL);
  private readonly played = inject(PlayedRounds).played;

  protected readonly archive = httpResource(() => `${this.baseUrl}/rounds/archive`, {
    parse: parseArchive,
  });

  /** The rounds to list, newest first, with their date label and whether this browser has played them. */
  protected readonly rounds = computed(() =>
    this.archive.hasValue()
      ? this.archive.value().map((round) => ({
          number: round.number,
          label: formatRoundDate(round.date),
          played: this.played().has(round.number),
        }))
      : null,
  );
}
