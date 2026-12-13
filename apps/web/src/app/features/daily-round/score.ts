import { LatLng, haversineKm } from '../../shared/geo';
import { Guess } from './round-state';

/** Points available for the location and for the year of one photo. */
export const MAX_PART_POINTS = 500;
export const MAX_PHOTO_POINTS = 2 * MAX_PART_POINTS;
export const PHOTOS_PER_ROUND = 10;
export const MAX_ROUND_POINTS = PHOTOS_PER_ROUND * MAX_PHOTO_POINTS;
/** A pin this close to the venue (km) counts as inside it. */
export const VENUE_RADIUS_KM = 0.5;
/** Distance (km) over which the location points halve. */
export const LOCATION_HALF_LIFE_KM = 250;
/** Years over which the year points halve. */
export const YEAR_HALF_LIFE = 2;

export interface Answer {
  readonly location: LatLng;
  readonly year: number;
}

export interface PhotoScore {
  /** Null when the player had no pin. */
  readonly distanceKm: number | null;
  readonly yearGap: number;
  readonly locationPoints: number;
  readonly yearPoints: number;
  readonly points: number;
}

export const locationPoints = (distanceKm: number) =>
  Math.round(
    MAX_PART_POINTS * 2 ** (-Math.max(0, distanceKm - VENUE_RADIUS_KM) / LOCATION_HALF_LIFE_KM),
  );

export const yearPoints = (yearGap: number) =>
  Math.round(MAX_PART_POINTS * 2 ** (-yearGap / YEAR_HALF_LIFE));

/** Scores one guess against its answer (see docs/scoring.md). No pin scores 0 for location. */
export function scoreGuess(answer: Answer, guess: Guess): PhotoScore {
  const distanceKm = guess.pin ? haversineKm(guess.pin, answer.location) : null;
  const yearGap = Math.abs(guess.year - answer.year);
  const location = distanceKm === null ? 0 : locationPoints(distanceKm);
  const year = yearPoints(yearGap);
  return {
    distanceKm,
    yearGap,
    locationPoints: location,
    yearPoints: year,
    points: location + year,
  };
}
