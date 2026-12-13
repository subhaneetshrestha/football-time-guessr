import { DailyRound } from './daily-round.model';
import {
  GUESS_MS,
  atTime,
  chooseYear,
  dropPin,
  lockIn,
  nextPhoto,
  startPhoto,
} from './round-state';

const timeline = { startYear: 1900, endYear: 2000 };
const round = { timeline, photos: [{}, {}] } as unknown as DailyRound;
const pin = { lat: 1, lng: 2 };

describe('round state', () => {
  it('starts guessing with no pin, mid-timeline year and a deadline', () => {
    expect(startPhoto(0, timeline, 1000)).toEqual({
      kind: 'guessing',
      index: 0,
      results: [],
      pin: null,
      year: 1950,
      deadline: 1000 + GUESS_MS,
    });
  });

  it('will not lock in without a pin', () => {
    const state = startPhoto(0, timeline, 0);
    expect(lockIn(state)).toBe(state);
  });

  it('locks in as settled, not timed out', () => {
    const state = lockIn(dropPin(startPhoto(0, timeline, 0), pin));
    expect(state).toEqual({
      kind: 'settled',
      index: 0,
      results: [],
      pin,
      year: 1950,
      timedOut: false,
    });
  });

  it('times out at the deadline, keeping a missing pin', () => {
    const state = startPhoto(0, timeline, 0);
    expect(atTime(state, GUESS_MS - 1)).toBe(state);
    expect(atTime(state, GUESS_MS)).toEqual({
      kind: 'settled',
      index: 0,
      results: [],
      pin: null,
      year: 1950,
      timedOut: true,
    });
  });

  it('advances from either kind of settled state, keeping every settled guess', () => {
    const timedOut = atTime(startPhoto(0, timeline, 0), GUESS_MS);
    const second = nextPhoto(timedOut, round, 5);
    expect(second).toMatchObject({
      kind: 'guessing',
      index: 1,
      results: [{ pin: null, year: 1950, timedOut: true }],
    });
    const settled = lockIn(chooseYear(dropPin(second, pin), 1960));
    expect(nextPhoto(settled, round, 5)).toEqual({
      kind: 'fullTime',
      results: [
        { pin: null, year: 1950, timedOut: true },
        { pin, year: 1960, timedOut: false },
      ],
    });
    expect(nextPhoto(second, round, 5)).toBe(second);
  });
});
