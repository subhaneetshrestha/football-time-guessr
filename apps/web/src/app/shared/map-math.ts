import { clamp } from './clamp';
import { LatLng } from './geo';

/** A GeoJSON-style `[lng, lat]` pair. */
export type LngLat = [lng: number, lat: number];

const toRadians = (degrees: number) => (degrees * Math.PI) / 180;
const toDegrees = (radians: number) => (radians * 180) / Math.PI;

/** Wraps a longitude into [-180, 180). */
export const wrapLng = (lng: number) => ((((lng + 180) % 360) + 360) % 360) - 180;

export const ARROW_KEYS = ['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'] as const;
export type ArrowKey = (typeof ARROW_KEYS)[number];

export const isArrowKey = (key: string): key is ArrowKey =>
  (ARROW_KEYS as readonly string[]).includes(key);

/** Degrees the pin moves per arrow press before the map has loaded. */
export const DEFAULT_KEY_STEP_DEGREES = 5;
/** An arrow press moves the pin this fraction of the visible width. */
const KEY_STEP_FRACTION = 0.1;
const MAP_TILE_SIZE_PX = 512;

/** One arrow press in degrees: a tenth of the longitude span the map shows at `zoom`. */
export function keyStepDegrees(zoom: number, widthPx: number): number {
  const visibleDegrees = Math.min(180, (360 * widthPx) / (MAP_TILE_SIZE_PX * 2 ** zoom));
  return visibleDegrees * KEY_STEP_FRACTION;
}

/**
 * The pin after an arrow press. With no pin yet, the press drops one at `centre`.
 * Latitude stops at the poles; longitude wraps around the antimeridian.
 */
export function nudgePin(pin: LatLng | null, key: ArrowKey, step: number, centre: LatLng): LatLng {
  if (!pin) return { lat: clamp(centre.lat, -90, 90), lng: wrapLng(centre.lng) };
  const delta = {
    ArrowUp: { lat: step, lng: 0 },
    ArrowDown: { lat: -step, lng: 0 },
    ArrowLeft: { lat: 0, lng: -step },
    ArrowRight: { lat: 0, lng: step },
  }[key];
  return { lat: clamp(pin.lat + delta.lat, -90, 90), lng: wrapLng(pin.lng + delta.lng) };
}

/**
 * Points along the great circle from `a` to `b`, as line segments. A line that crosses the
 * antimeridian is cut there into two segments, so every longitude stays within [-180, 180].
 */
export function greatCircleArc(a: LatLng, b: LatLng, steps = 64): LngLat[][] {
  const start = toCartesian(a);
  const end = toCartesian(b);
  const angle = Math.atan2(Math.hypot(...cross(start, end)), dot(start, end));
  // Coincident points have no arc; antipodal points have infinitely many, so draw a straight line.
  const straight = angle < 1e-9 || Math.PI - angle < 1e-9;
  const points: LngLat[] = [[a.lng, a.lat]];
  if (!straight) {
    for (let i = 1; i < steps; i++) {
      const t = i / steps;
      const wa = Math.sin((1 - t) * angle) / Math.sin(angle);
      const wb = Math.sin(t * angle) / Math.sin(angle);
      points.push(
        fromCartesian([
          wa * start[0] + wb * end[0],
          wa * start[1] + wb * end[1],
          wa * start[2] + wb * end[2],
        ]),
      );
    }
  }
  points.push([b.lng, b.lat]);
  return splitAtAntimeridian(points);
}

type Vec3 = readonly [number, number, number];
const dot = (u: Vec3, v: Vec3) => u[0] * v[0] + u[1] * v[1] + u[2] * v[2];
const cross = (u: Vec3, v: Vec3): Vec3 => [
  u[1] * v[2] - u[2] * v[1],
  u[2] * v[0] - u[0] * v[2],
  u[0] * v[1] - u[1] * v[0],
];

function toCartesian({ lat, lng }: LatLng): Vec3 {
  const phi = toRadians(lat);
  const lambda = toRadians(lng);
  return [Math.cos(phi) * Math.cos(lambda), Math.cos(phi) * Math.sin(lambda), Math.sin(phi)];
}

function fromCartesian([x, y, z]: Vec3): LngLat {
  return [toDegrees(Math.atan2(y, x)), toDegrees(Math.atan2(z, Math.hypot(x, y)))];
}

function splitAtAntimeridian(points: readonly LngLat[]): LngLat[][] {
  const segments: LngLat[][] = [[points[0]]];
  for (let i = 1; i < points.length; i++) {
    const [prevLng, prevLat] = points[i - 1];
    const [lng, lat] = points[i];
    if (Math.abs(lng - prevLng) > 180) {
      const edge = prevLng > 0 ? 180 : -180;
      const unwrappedLng = lng + (prevLng > 0 ? 360 : -360);
      const crossingLat = prevLat + ((edge - prevLng) / (unwrappedLng - prevLng)) * (lat - prevLat);
      segments[segments.length - 1].push([edge, crossingLat]);
      segments.push([[-edge, crossingLat]]);
    }
    segments[segments.length - 1].push([lng, lat]);
  }
  return segments;
}

/**
 * The box `[[west, south], [east, north]]` around both points, taking the shorter way round
 * the globe, so it may run past 180 degrees east.
 */
export function boundsAround(a: LatLng, b: LatLng): [LngLat, LngLat] {
  const bLng = a.lng + wrapLng(b.lng - a.lng);
  return [
    [Math.min(a.lng, bLng), Math.min(a.lat, b.lat)],
    [Math.max(a.lng, bLng), Math.max(a.lat, b.lat)],
  ];
}
