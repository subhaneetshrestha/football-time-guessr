import { haversineKm } from './geo';
import {
  DEFAULT_KEY_STEP_DEGREES,
  boundsAround,
  greatCircleArc,
  isArrowKey,
  keyStepDegrees,
  nudgePin,
  wrapLng,
} from './map-math';

describe('wrapLng', () => {
  it.each([
    [0, 0],
    [179, 179],
    [180, -180],
    [184, -176],
    [-181, 179],
    [540, -180],
  ])('wraps %s to %s', (lng, expected) => expect(wrapLng(lng)).toBe(expected));
});

describe('nudgePin', () => {
  const centre = { lat: 10, lng: 20 };

  it('drops the first pin at the centre', () => {
    expect(nudgePin(null, 'ArrowUp', 5, centre)).toEqual(centre);
  });

  it('moves one step in the arrow direction', () => {
    const pin = { lat: 0, lng: 0 };
    expect(nudgePin(pin, 'ArrowUp', 5, centre)).toEqual({ lat: 5, lng: 0 });
    expect(nudgePin(pin, 'ArrowDown', 5, centre)).toEqual({ lat: -5, lng: 0 });
    expect(nudgePin(pin, 'ArrowLeft', 5, centre)).toEqual({ lat: 0, lng: -5 });
    expect(nudgePin(pin, 'ArrowRight', 5, centre)).toEqual({ lat: 0, lng: 5 });
  });

  it('stops at the poles and wraps around the antimeridian', () => {
    expect(nudgePin({ lat: 88, lng: 0 }, 'ArrowUp', 5, centre).lat).toBe(90);
    expect(nudgePin({ lat: -88, lng: 0 }, 'ArrowDown', 5, centre).lat).toBe(-90);
    expect(nudgePin({ lat: 0, lng: 179 }, 'ArrowRight', 5, centre).lng).toBe(-176);
    expect(nudgePin({ lat: 0, lng: -179 }, 'ArrowLeft', 5, centre).lng).toBe(176);
  });

  it('recognises only the arrow keys', () => {
    expect(isArrowKey('ArrowLeft')).toBe(true);
    expect(isArrowKey('+')).toBe(false);
  });
});

describe('keyStepDegrees', () => {
  it('is a tenth of the visible width, and shrinks as the map zooms in', () => {
    expect(keyStepDegrees(2, 512)).toBeCloseTo(9);
    expect(keyStepDegrees(12, 512)).toBeCloseTo(0.00879, 4);
    expect(keyStepDegrees(0, 1024)).toBe(18);
    expect(DEFAULT_KEY_STEP_DEGREES).toBeGreaterThan(0);
  });
});

describe('greatCircleArc', () => {
  it('runs from the first point to the second along the shortest path', () => {
    const london = { lat: 51.5, lng: -0.12 };
    const tokyo = { lat: 35.68, lng: 139.69 };
    const [line] = greatCircleArc(london, tokyo);
    expect(line[0]).toEqual([london.lng, london.lat]);
    expect(line.at(-1)).toEqual([tokyo.lng, tokyo.lat]);
    // The great circle bows north of the straight lat/lng line.
    expect(Math.max(...line.map(([, lat]) => lat))).toBeGreaterThan(60);
    const along = line.map(([lng, lat]) => ({ lat, lng }));
    const total = along.slice(1).reduce((sum, p, i) => sum + haversineKm(along[i], p), 0);
    expect(total).toBeCloseTo(haversineKm(london, tokyo), 0);
  });

  it('splits at the antimeridian and keeps longitudes in range', () => {
    const segments = greatCircleArc({ lat: 0, lng: 179.5 }, { lat: 0, lng: -179.5 });
    expect(segments).toHaveLength(2);
    expect(segments[0].at(-1)).toEqual([180, expect.closeTo(0, 6)]);
    expect(segments[1][0]).toEqual([-180, expect.closeTo(0, 6)]);
    for (const [lng] of segments.flat()) expect(Math.abs(lng)).toBeLessThanOrEqual(180);
  });

  it('draws a single point pair when the points coincide', () => {
    const p = { lat: 10, lng: 10 };
    expect(greatCircleArc(p, p)).toEqual([
      [
        [10, 10],
        [10, 10],
      ],
    ]);
  });
});

describe('boundsAround', () => {
  it('boxes both points', () => {
    expect(boundsAround({ lat: 10, lng: 20 }, { lat: -5, lng: 30 })).toEqual([
      [20, -5],
      [30, 10],
    ]);
  });

  it('takes the short way across the antimeridian', () => {
    expect(boundsAround({ lat: 0, lng: 179 }, { lat: 1, lng: -179 })).toEqual([
      [179, 0],
      [181, 1],
    ]);
  });
});
