const FORMAT = new Intl.DateTimeFormat('en-GB', {
  weekday: 'short',
  day: 'numeric',
  month: 'short',
  year: 'numeric',
  timeZone: 'UTC',
});

/** "Fri 25 Dec 2026" from a YYYY-MM-DD date. Read in UTC so the viewer's zone never shifts it. */
export function formatRoundDate(isoDate: string): string {
  const parts = Object.fromEntries(
    FORMAT.formatToParts(new Date(`${isoDate}T00:00:00Z`)).map((p) => [p.type, p.value]),
  );
  return `${parts['weekday']} ${parts['day']} ${parts['month']} ${parts['year']}`;
}
