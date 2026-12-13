import { HttpErrorResponse, httpResource } from '@angular/common/http';
import {
  ChangeDetectionStrategy,
  Component,
  Signal,
  computed,
  effect,
  inject,
  input,
  linkedSignal,
} from '@angular/core';
import { toObservable, toSignal } from '@angular/core/rxjs-interop';
import { EMPTY, interval, map, startWith, switchMap } from 'rxjs';
import { API_BASE_URL } from '../../core/api-base-url';
import { PlayedRounds } from '../../core/played-rounds';
import { Telemetry } from '../../core/telemetry/telemetry';
import { Button } from '../../shared/ui/button';
import { Countdown } from '../../shared/ui/countdown';
import { LatLng } from '../../shared/geo';
import { formatRoundDate } from '../../shared/round-date';
import { WorldMap } from '../../shared/ui/world-map';
import { PhotoFrame } from '../../shared/ui/photo-frame';
import { RoundTracker } from '../../shared/ui/round-tracker';
import { YearSlider } from '../../shared/ui/year-slider';
import { DailyRound, Photo, parseDailyRound } from './daily-round.model';
import { FullTime } from './full-time';
import { LightsOut } from './lights-out';
import { LoadError } from './load-error';
import { RevealPanel } from './reveal-panel';
import { RoundNotFound } from './round-not-found';
import { PhotoScore, scoreGuess } from './score';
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

type RequestedRound =
  | { readonly kind: 'today' }
  | { readonly kind: 'past'; readonly number: number }
  | { readonly kind: 'invalid' };

type View =
  | { readonly kind: 'loading' }
  | { readonly kind: 'error' }
  | { readonly kind: 'notFound' }
  | {
      readonly kind: 'fullTime';
      readonly round: DailyRound;
      /** Points per photo, in order, and their sum. */
      readonly points: readonly number[];
      readonly totalPoints: number;
    }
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
      readonly settled: {
        readonly timedOut: boolean;
        readonly nextLabel: string;
        readonly score: PhotoScore;
        /** Points so far in the round, this photo included. */
        readonly roundPoints: number;
      } | null;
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
    WorldMap,
    RevealPanel,
    RoundNotFound,
    RoundTracker,
    YearSlider,
  ],
  templateUrl: './daily-round.html',
})
export class DailyRoundPage {
  private readonly baseUrl = inject(API_BASE_URL);
  private readonly telemetry = inject(Telemetry);

  private readonly played = inject(PlayedRounds);

  readonly number = input<string>();

  private readonly requested = computed((): RequestedRound => {
    const raw = this.number();
    if (raw === undefined) return { kind: 'today' };
    return /^[1-9]\d*$/.test(raw) ? { kind: 'past', number: Number(raw) } : { kind: 'invalid' };
  });

  private readonly url = computed(() => {
    const requested = this.requested();
    switch (requested.kind) {
      case 'today':
        return `${this.baseUrl}/rounds/daily`;
      case 'past':
        return `${this.baseUrl}/rounds/${requested.number}`;
      case 'invalid':
        return undefined;
    }
  });

  protected readonly rounds = httpResource(this.url, { parse: parseDailyRound });

  private readonly notFound = computed(() => {
    if (this.requested().kind === 'invalid') return true;
    const error = this.rounds.error();
    const cause = error?.cause ?? error;
    return cause instanceof HttpErrorResponse && cause.status === 404;
  });

  protected readonly archived = computed(() => this.requested().kind !== 'today');

  protected readonly heading = computed(() => {
    const round = this.round();
    if (round === null) return null;
    return {
      title: $localize`:badge|Sticker with the round's number@@roundBadge:Round #${round.number}:number:`,
      date: this.archived() ? formatRoundDate(round.date) : null,
    };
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

  /** The score of every photo guessed so far, derived from the guesses and the photos. */
  private readonly scores = computed<readonly PhotoScore[]>(() => {
    const round = this.round();
    const state = this.state();
    if (round === null || state === null) return [];
    const guesses =
      state.kind === 'settled'
        ? [...state.results, { pin: state.pin, year: state.year, timedOut: state.timedOut }]
        : state.results;
    return guesses.map((guess, i) => scoreGuess(round.photos[i], guess));
  });

  /** Everything the template shows, narrowed once: the page is in exactly one of these views. */
  protected readonly view = computed<View>(() => {
    const round = this.round();
    const state = this.state();
    if (this.notFound()) return { kind: 'notFound' };
    if (this.rounds.error()) return { kind: 'error' };
    if (round === null || state === null) return { kind: 'loading' };
    const scores = this.scores();
    const sum = scores.reduce((total, score) => total + score.points, 0);
    if (state.kind === 'fullTime') {
      return {
        kind: 'fullTime',
        round,
        points: scores.map((score) => score.points),
        totalPoints: sum,
      };
    }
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
              score: scores[state.index],
              roundPoints: sum,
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
    if (!round) return;
    this.act((state, now) => nextPhoto(state, round, now));
    if (this.progress()?.kind === 'fullTime') this.played.record(round.number);
  }

  /** Apply a move to the state as of this instant, so no guess lands after its deadline. */
  private act(move: (state: RoundState, now: number) => RoundState): void {
    const now = Date.now();
    this.progress.update((progress) => progress && move(atTime(progress, now), now));
  }

  protected reload(): void {
    this.telemetry.track({ name: 'round_load_retried' });
    this.rounds.reload();
  }

  protected photoEvent(
    name: 'photo_zoomed' | 'attribution_opened',
    roundDate: string,
    photoIndex: number,
  ): void {
    this.telemetry.track({ name, props: { round_date: roundDate, photo_index: photoIndex } });
  }

  /** Photos locked in and timed out so far in this round, for `round_completed`. */
  private tally = { lockedIn: 0, timedOut: 0 };
  /** The state the report effect last saw, so it can tell which transition just happened. */
  private reported: RoundState | null = null;

  /** Reports the load outcome; leaves Angular, so it is an effect. */
  private readonly reportLoadFailure = effect(() => {
    const error = this.rounds.error();
    if (!error || this.notFound()) return;
    const cause = error.cause ?? error;
    const reason =
      cause instanceof HttpErrorResponse
        ? cause.status === 0
          ? 'network'
          : 'server'
        : 'invalid_response';
    this.telemetry.track({ name: 'round_load_failed', props: { reason } });
  });

  /** Reports each state transition: round start, lock-in, timeout, and full time. */
  private readonly reportProgress = effect(() => {
    const round = this.round();
    const state = this.state();
    const previous = this.reported;
    this.reported = state;
    if (round === null || state === null) return;
    const roundDate = round.date;
    if (state.kind === 'guessing' && state.index === 0 && previous?.kind !== 'guessing') {
      this.tally = { lockedIn: 0, timedOut: 0 };
      this.telemetry.track({
        name: 'round_started',
        props: { round_date: roundDate, photo_count: round.photos.length },
      });
    } else if (state.kind === 'settled' && previous?.kind === 'guessing') {
      if (state.timedOut) {
        this.tally.timedOut++;
        this.telemetry.track({
          name: 'guess_timed_out',
          props: {
            round_date: roundDate,
            photo_index: state.index,
            had_pin: previous.pin !== null,
          },
        });
      } else {
        this.tally.lockedIn++;
        this.telemetry.track({
          name: 'guess_locked_in',
          props: {
            round_date: roundDate,
            photo_index: state.index,
            seconds_left: Math.max(0, Math.ceil((previous.deadline - Date.now()) / 1000)),
          },
        });
      }
    } else if (state.kind === 'fullTime' && previous?.kind === 'settled') {
      this.telemetry.track({
        name: 'round_completed',
        props: {
          round_date: roundDate,
          locked_in_count: this.tally.lockedIn,
          timed_out_count: this.tally.timedOut,
        },
      });
    }
  });
}
