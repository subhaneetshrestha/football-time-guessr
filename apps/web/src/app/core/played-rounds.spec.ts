import { TestBed } from '@angular/core/testing';
import { PLAYED_ROUNDS_KEY, PlayedRounds } from './played-rounds';

describe('PlayedRounds', () => {
  beforeEach(() => localStorage.clear());
  afterEach(() => vi.restoreAllMocks());

  const create = () => TestBed.inject(PlayedRounds);

  it('starts empty', () => {
    expect(create().played().size).toBe(0);
  });

  it('remembers a recorded round across instances', () => {
    create().record(3);
    TestBed.tick();
    TestBed.resetTestingModule();
    expect(create().played().has(3)).toBe(true);
  });

  it('ignores corrupt storage', () => {
    localStorage.setItem(PLAYED_ROUNDS_KEY, '{not json');
    expect(create().played().size).toBe(0);
  });

  it('ignores storage of the wrong shape', () => {
    localStorage.setItem(PLAYED_ROUNDS_KEY, JSON.stringify({ a: 1 }));
    expect(create().played().size).toBe(0);
    localStorage.setItem(PLAYED_ROUNDS_KEY, JSON.stringify([2, 'x', -1, 1.5]));
    TestBed.resetTestingModule();
    expect([...create().played()]).toEqual([2]);
  });

  it('keeps working when storage throws', () => {
    vi.spyOn(Storage.prototype, 'getItem').mockImplementation(() => {
      throw new Error('blocked');
    });
    vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new Error('blocked');
    });
    const played = create();
    played.record(5);
    expect(() => TestBed.tick()).not.toThrow();
    expect(played.played().has(5)).toBe(true);
  });
});
