import { Attribution } from '../../shared/attribution';
import { LatLng } from '../../shared/geo';

export interface Photo {
  readonly id: string;
  readonly imageUrl: string;
  /** ISO date, YYYY-MM-DD. */
  readonly takenAt: string;
  /** The year of `takenAt`. */
  readonly year: number;
  /** Gives the answer away: show only after lock-in. */
  readonly title: string;
  /** Gives the answer away: show only after lock-in. */
  readonly description: string;
  readonly location: LatLng & { readonly name: string };
  readonly attribution: Attribution;
}

export interface DailyRound {
  /** The round's one-based number; round 1 is the first day. */
  readonly number: number;
  readonly date: string;
  readonly timeline: { readonly startYear: number; readonly endYear: number };
  readonly photos: readonly Photo[];
}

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
  const locationPath = `${path}.location`;
  const attributionPath = `${path}.attribution`;
  const location = record(obj['location'], locationPath);
  const attribution = record(obj['attribution'], attributionPath);
  const takenAt = text(obj, 'takenAt', path);
  return {
    id: text(obj, 'id', path),
    imageUrl: text(obj, 'imageUrl', path),
    takenAt,
    year: yearOfDate(takenAt, path),
    title: text(obj, 'title', path),
    description: text(obj, 'description', path),
    location: {
      lat: num(location, 'lat', locationPath),
      lng: num(location, 'lng', locationPath),
      name: text(location, 'name', locationPath),
    },
    attribution: {
      artist: text(attribution, 'artist', attributionPath),
      license: text(attribution, 'license', attributionPath),
      sourceUrl: text(attribution, 'sourceUrl', attributionPath),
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
    number: num(obj, 'number', 'response'),
    date: text(obj, 'date', 'response'),
    timeline: {
      startYear: num(timeline, 'startYear', 'timeline'),
      endYear: num(timeline, 'endYear', 'timeline'),
    },
    photos: photos.map(parsePhoto),
  };
}
