import { Attribution } from '../../shared/attribution';
import { LatLng } from '../../shared/geo';

export type DatePrecision = 'day' | 'month' | 'year';
export type Difficulty = 'easy' | 'medium' | 'tricky' | 'hard';

export interface Photo {
  readonly id: string;
  readonly imageUrl: string;
  /** ISO date, YYYY-MM-DD. */
  readonly takenAt: string;
  /** The year of `takenAt`. */
  readonly year: number;
  readonly datePrecision: DatePrecision;
  /** Gives the answer away: show only after lock-in. */
  readonly title: string;
  /** Gives the answer away: show only after lock-in. */
  readonly description: string;
  readonly location: LatLng & { readonly name: string };
  readonly difficulty: Difficulty;
  readonly attribution: Attribution;
}

export interface DailyRound {
  readonly date: string;
  readonly timeline: { readonly startYear: number; readonly endYear: number };
  readonly photos: readonly Photo[];
}

const PRECISIONS: readonly DatePrecision[] = ['day', 'month', 'year'];
const DIFFICULTIES: readonly Difficulty[] = ['easy', 'medium', 'tricky', 'hard'];

type Json = Record<string, unknown>;

function record(value: unknown, path: string): Json {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    throw new Error(`Daily round: ${path} must be an object`);
  }
  return value as Json;
}

function text(obj: Json, key: string, path: string): string {
  const value = obj[key];
  if (typeof value !== 'string') throw new Error(`Daily round: ${path}.${key} must be a string`);
  return value;
}

function num(obj: Json, key: string, path: string): number {
  const value = obj[key];
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    throw new Error(`Daily round: ${path}.${key} must be a number`);
  }
  return value;
}

function oneOf<T extends string>(obj: Json, key: string, allowed: readonly T[], path: string): T {
  const value = text(obj, key, path);
  const match = allowed.find((candidate) => candidate === value);
  if (match === undefined)
    throw new Error(`Daily round: ${path}.${key} is not one of ${allowed.join(', ')}`);
  return match;
}

const ISO_DATE = /^(\d{4})-(\d{2})-(\d{2})$/;

/** Reads a YYYY-MM-DD date and returns its year, or throws if it is not a real calendar day. */
function yearOfDate(takenAt: string, path: string): number {
  const fail = () => new Error(`Daily round: ${path}.takenAt must be a YYYY-MM-DD date`);
  const match = ISO_DATE.exec(takenAt);
  if (!match) throw fail();
  const [year, month, day] = match.slice(1).map(Number);
  const date = new Date(Date.UTC(year, month - 1, day));
  if (date.getUTCMonth() !== month - 1 || date.getUTCDate() !== day) throw fail();
  return year;
}

function parsePhoto(raw: unknown, index: number): Photo {
  const path = `photos[${index}]`;
  const obj = record(raw, path);
  const location = record(obj['location'], `${path}.location`);
  const attribution = record(obj['attribution'], `${path}.attribution`);
  const takenAt = text(obj, 'takenAt', path);
  return {
    id: text(obj, 'id', path),
    imageUrl: text(obj, 'imageUrl', path),
    takenAt,
    year: yearOfDate(takenAt, path),
    datePrecision: oneOf(obj, 'datePrecision', PRECISIONS, path),
    title: text(obj, 'title', path),
    description: text(obj, 'description', path),
    location: {
      lat: num(location, 'lat', `${path}.location`),
      lng: num(location, 'lng', `${path}.location`),
      name: text(location, 'name', `${path}.location`),
    },
    difficulty: oneOf(obj, 'difficulty', DIFFICULTIES, path),
    attribution: {
      artist: text(attribution, 'artist', `${path}.attribution`),
      license: text(attribution, 'license', `${path}.attribution`),
      sourceUrl: text(attribution, 'sourceUrl', `${path}.attribution`),
    },
  };
}

/** HTTP boundary: turns an unknown response body into a DailyRound or throws. */
export function parseDailyRound(raw: unknown): DailyRound {
  const obj = record(raw, 'response');
  const timeline = record(obj['timeline'], 'timeline');
  const photos = obj['photos'];
  if (!Array.isArray(photos) || photos.length === 0) {
    throw new Error('Daily round: photos must be a non-empty array');
  }
  return {
    date: text(obj, 'date', 'response'),
    timeline: {
      startYear: num(timeline, 'startYear', 'timeline'),
      endYear: num(timeline, 'endYear', 'timeline'),
    },
    photos: photos.map(parsePhoto),
  };
}
