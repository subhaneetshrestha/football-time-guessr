import { parseDailyRound } from './daily-round.model';

const photo = {
  id: 'Q1',
  imageUrl: 'https://img.test/1.jpg',
  takenAt: '2001-06-13',
  title: 't',
  description: 'd',
  location: { lat: 1, lng: 2, name: 'v' },
  attribution: { artist: 'a', license: 'l', sourceUrl: 'https://s.test' },
};
const body = {
  number: 12,
  date: '2026-12-25',
  timeline: { startYear: 1872, endYear: 2026 },
  photos: [photo],
};

describe('parseDailyRound', () => {
  it('parses the round number', () => {
    expect(parseDailyRound(body).number).toBe(12);
  });

  it('rejects a missing number', () => {
    expect(() => parseDailyRound({ ...body, number: undefined })).toThrow(/number/);
  });

  it('rejects a number that is not a number', () => {
    expect(() => parseDailyRound({ ...body, number: '12' })).toThrow(/number/);
  });
});
