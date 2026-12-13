import { haversineKm } from '../../shared/geo';
import { locationPoints, scoreGuess, yearPoints } from './score';

describe('location points', () => {
  it.each([
    [0, 500],
    [0.5, 500],
    [1, 499],
    [5, 494],
    [25, 467],
    [100, 379],
    [250, 250],
    [500, 125],
    [1000, 31],
    [2000, 2],
    [5000, 0],
  ])('%s km scores %s', (km, points) => expect(locationPoints(km)).toBe(points));
});

describe('year points', () => {
  it.each([
    [0, 500],
    [1, 354],
    [2, 250],
    [3, 177],
    [5, 88],
    [10, 16],
    [20, 0],
  ])('a gap of %s years scores %s', (gap, points) => expect(yearPoints(gap)).toBe(points));
});

describe('scoreGuess', () => {
  const kharkiv = { lat: 49.980858, lng: 36.261703 };
  const answer = { location: kharkiv, year: 2010 };

  it.each([
    ['Kyiv to Kharkiv', { lat: 50.4333, lng: 30.5214 }, kharkiv, 411.497, 160],
    ['Wembley to Kharkiv', { lat: 51.556, lng: -0.2796 }, kharkiv, 2548.903, 0],
    ['across the antimeridian', { lat: 0, lng: 179.5 }, { lat: 0, lng: -179.5 }, 111.195, 368],
  ])('%s', (_name, pin, venue, km, points) => {
    expect(haversineKm(pin, venue)).toBeCloseTo(km, 3);
    const score = scoreGuess({ location: venue, year: 2010 }, { pin, year: 2010, timedOut: false });
    expect(score.locationPoints).toBe(points);
  });

  it('adds the location and year points', () => {
    const score = scoreGuess(answer, {
      pin: { lat: 50.4333, lng: 30.5214 },
      year: 2013,
      timedOut: false,
    });
    expect(score.yearGap).toBe(3);
    expect(score).toMatchObject({ locationPoints: 160, yearPoints: 177, points: 337 });
    expect(score.distanceKm).toBeCloseTo(411.497, 3);
  });

  it('scores a timed-out guess with no pin on the year alone', () => {
    expect(scoreGuess(answer, { pin: null, year: 1949, timedOut: true })).toEqual({
      distanceKm: null,
      yearGap: 61,
      locationPoints: 0,
      yearPoints: 0,
      points: 0,
    });
    expect(scoreGuess(answer, { pin: null, year: 2011, timedOut: true })).toEqual({
      distanceKm: null,
      yearGap: 1,
      locationPoints: 0,
      yearPoints: 354,
      points: 354,
    });
  });
});
