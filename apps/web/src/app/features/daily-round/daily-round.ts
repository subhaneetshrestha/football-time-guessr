import { httpResource } from '@angular/common/http';
import {
  ChangeDetectionStrategy,
  Component,
  Signal,
  computed,
  inject,
  linkedSignal,
} from '@angular/core';
import { toObservable, toSignal } from '@angular/core/rxjs-interop';
import { EMPTY, interval, map, startWith, switchMap } from 'rxjs';
import { API_BASE_URL } from '../../core/api-base-url';
import { Button } from '../../shared/ui/button';
import { Countdown } from '../../shared/ui/countdown';
import { LatLng } from '../../shared/geo';
import { PitchMap } from '../../shared/ui/pitch-map';
import { PhotoFrame } from '../../shared/ui/photo-frame';
import { RoundTracker } from '../../shared/ui/round-tracker';
import { YearSlider } from '../../shared/ui/year-slider';
import { DailyRound, Photo, parseDailyRound } from './daily-round.model';
import { FullTime } from './full-time';
import { LightsOut } from './lights-out';
import { LoadError } from './load-error';
import { RevealPanel } from './reveal-panel';
import {
  GUESS_MS,
  RoundState,
  atTime,
  chooseYear,
  dropPin,
  lockIn,
  nextPhoto,
  startPhoto,
} from './round-state';

type View =
  | { readonly kind: 'loading' }
  | { readonly kind: 'error' }
  | { readonly kind: 'fullTime'; readonly round: DailyRound }
  | {
      readonly kind: 'photo';
      readonly round: DailyRound;
      readonly photo: Photo;
      /** One-based position of the photo, and how many there are. */
      readonly number: number;
      readonly total: number;
      readonly pin: LatLng | null;
      readonly year: number;
      readonly alt: string;
      readonly caption: string;
      /** The guess is over (locked in or timed out), so the map and slider are frozen. */
      readonly locked: boolean;
      /** Where and when the photo was taken; null until the guess is over. */
      readonly answerLocation: LatLng | null;
      readonly answerYear: number | null;
      /** Present only while the guess is open. */
      readonly guessing: { readonly awaitingPin: boolean } | null;
      /** Present only once the guess is over. */
      readonly settled: { readonly timedOut: boolean; readonly nextLabel: string } | null;
    };

/** How often the clock re-reads the time; also the countdown ring's animation step. */
const TICK_MS = 250;

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-daily-round',
  imports: [
    Button,
    Countdown,
    FullTime,
    LightsOut,
    LoadError,
    PhotoFrame,
    PitchMap,
    RevealPanel,
    RoundTracker,
    YearSlider,
  ],
  templateUrl: './daily-round.html',
})
export class DailyRoundPage {
  private readonly baseUrl = inject(API_BASE_URL);

  protected readonly rounds = httpResource(() => `${this.baseUrl}/rounds/daily`, {
    parse: parseDailyRound,
  });

  protected readonly round = computed(() => (this.rounds.hasValue() ? this.rounds.value() : null));

  /** The clock: advances only while a guess is open, and idles on every other screen. */
  private readonly now: Signal<number> = toSignal(
    toObservable(computed<boolean>(() => this.state()?.kind === 'guessing')).pipe(
      switchMap((guessing) =>
        guessing
          ? interval(TICK_MS).pipe(
              startWith(0),
              map(() => Date.now()),
            )
          : EMPTY,
      ),
    ),
    { initialValue: Date.now() },
  );

  /** What the player has done. Resets to photo 1 whenever a round (re)loads. */
  private readonly progress = linkedSignal<DailyRound | null, RoundState | null>({
    source: this.round,
    computation: (round) => (round ? startPhoto(0, round.timeline, Date.now()) : null),
  });

  /** The state as of now: a guess past its deadline has timed out. */
  protected readonly state = computed<RoundState | null>(() => {
    const progress = this.progress();
    return progress && atTime(progress, this.now());
  });

  protected readonly guessMs = GUESS_MS;
  protected readonly remainingMs = computed(() => {
    const state = this.state();
    // The clock lags up to one tick behind a deadline set just now, so cap at the full time.
    return state?.kind === 'guessing' ? Math.min(GUESS_MS, state.deadline - this.now()) : 0;
  });

  /** Everything the template shows, narrowed once: the page is in exactly one of these views. */
  protected readonly view = computed<View>(() => {
    const round = this.round();
    const state = this.state();
    if (this.rounds.error()) return { kind: 'error' };
    if (round === null || state === null) return { kind: 'loading' };
    if (state.kind === 'fullTime') return { kind: 'fullTime', round };
    const photo = round.photos[state.index];
    const isLast = state.index === round.photos.length - 1;
    const settled = state.kind === 'settled';
    return {
      kind: 'photo',
      round,
      photo,
      number: state.index + 1,
      total: round.photos.length,
      pin: state.pin,
      year: state.year,
      alt: $localize`:photo alt|Alt text for the photo, which must not name the answer@@photoAlt:Photo ${state.index + 1}:index: of ${round.photos.length}:total:`,
      caption: settled
        ? photo.title
        : $localize`:caption|Prompt under the photo while guessing@@guessCaption:Where and when was this taken?`,
      locked: settled,
      answerLocation: settled ? photo.location : null,
      answerYear: settled ? photo.year : null,
      guessing: state.kind === 'guessing' ? { awaitingPin: state.pin === null } : null,
      settled:
        state.kind === 'settled'
          ? {
              timedOut: state.timedOut,
              nextLabel: isLast
                ? $localize`:button|Finish the round after the last photo@@finishButton:Blow the final whistle`
                : $localize`:button|Go to the next photo@@nextPhotoButton:Next photo`,
            }
          : null,
    };
  });

  /** The tracker in the header: how many photos, and which one the player is on. */
  protected readonly tracker = computed(() => {
    const view = this.view();
    switch (view.kind) {
      case 'photo':
        return { total: view.round.photos.length, current: view.number - 1 };
      case 'fullTime':
        return { total: view.round.photos.length, current: view.round.photos.length };
      default:
        return null;
    }
  });

  protected placePin(pin: LatLng): void {
    this.act((state) => dropPin(state, pin));
  }

  protected setYear(year: number): void {
    this.act((state) => chooseYear(state, year));
  }

  protected lockIn(): void {
    this.act(lockIn);
  }

  protected next(): void {
    const round = this.round();
    if (round) this.act((state, now) => nextPhoto(state, round, now));
  }

  /** Apply a move to the state as of this instant, so no guess lands after its deadline. */
  private act(move: (state: RoundState, now: number) => RoundState): void {
    const now = Date.now();
    this.progress.update((progress) => progress && move(atTime(progress, now), now));
  }

  protected reload(): void {
    this.rounds.reload();
  }
}
