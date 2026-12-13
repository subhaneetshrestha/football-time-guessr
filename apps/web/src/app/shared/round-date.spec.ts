import { formatRoundDate } from './round-date';

describe('formatRoundDate', () => {
  it('formats a date as weekday, day, month and year', () => {
    expect(formatRoundDate('2026-12-25')).toBe('Fri 25 Dec 2026');
    expect(formatRoundDate('2026-12-14')).toBe('Mon 14 Dec 2026');
  });
});
