import { LatLng } from '../../shared/geo';
import { DailyRound } from './daily-round.model';

/** How long the player has to guess each photo. */
export const GUESS_MS = 40_000;

/** What the player settled on for one photo. */
export interface Guess {
  readonly pin: LatLng | null;
  readonly year: number;
  readonly timedOut: boolean;
}

/** Where the player is in the round. Each variant carries only the data that exists in it. */
export type RoundState =
  | {
      readonly kind: 'guessing';
      readonly index: number;
      /** The guesses for the photos already finished, in order. */
      readonly results: readonly Guess[];
      readonly pin: LatLng | null;
      readonly year: number;
      /** Epoch milliseconds when the guess times out. */
      readonly deadline: number;
    }
  | {
      /** The guess is over: locked in, or out of time (`timedOut`, and then the pin may be unset). */
      readonly kind: 'settled';
      readonly index: number;
      /** The guesses for the photos before this one. */
      readonly results: readonly Guess[];
      readonly pin: LatLng | null;
      readonly year: number;
      readonly timedOut: boolean;
    }
  | {
      readonly kind: 'fullTime';
      /** One guess per photo. */
      readonly results: readonly Guess[];
    };

/** A state that belongs to a photo, as opposed to the end of the round. */
export type PhotoState = Exclude<RoundState, { readonly kind: 'fullTime' }>;

export function startPhoto(
  index: number,
  timeline: DailyRound['timeline'],
  now: number,
  results: readonly Guess[] = [],
): RoundState {
  return {
    kind: 'guessing',
    index,
    results,
    pin: null,
    year: Math.round((timeline.startYear + timeline.endYear) / 2),
    deadline: now + GUESS_MS,
  };
}

/** The state as of `now`: a guess past its deadline has timed out. */
export function atTime(state: RoundState, now: number): RoundState {
  if (state.kind !== 'guessing' || now < state.deadline) return state;
  return {
    kind: 'settled',
    index: state.index,
    results: state.results,
    pin: state.pin,
    year: state.year,
    timedOut: true,
  };
}

export function dropPin(state: RoundState, pin: LatLng): RoundState {
  return state.kind === 'guessing' ? { ...state, pin } : state;
}

export function chooseYear(state: RoundState, year: number): RoundState {
  return state.kind === 'guessing' ? { ...state, year } : state;
}

export function lockIn(state: RoundState): RoundState {
  return state.kind === 'guessing' && state.pin !== null
    ? {
        kind: 'settled',
        index: state.index,
        results: state.results,
        pin: state.pin,
        year: state.year,
        timedOut: false,
      }
    : state;
}

export function nextPhoto(state: RoundState, round: DailyRound, now: number): RoundState {
  if (state.kind !== 'settled') return state;
  const results = [
    ...state.results,
    { pin: state.pin, year: state.year, timedOut: state.timedOut },
  ];
  const next = state.index + 1;
  return next < round.photos.length
    ? startPhoto(next, round.timeline, now, results)
    : { kind: 'fullTime', results };
}
