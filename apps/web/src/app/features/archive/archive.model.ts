export interface ArchiveRound {
  readonly number: number;
  /** ISO date, YYYY-MM-DD. */
  readonly date: string;
}

function parseArchiveRound(raw: unknown, index: number): ArchiveRound {
  const path = `rounds[${index}]`;
  if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) {
    throw new Error(`Archive: ${path} must be an object`);
  }
  const { number, date } = raw as Record<string, unknown>;
  if (typeof number !== 'number' || !Number.isInteger(number)) {
    throw new Error(`Archive: ${path}.number must be an integer`);
  }
  if (typeof date !== 'string') throw new Error(`Archive: ${path}.date must be a string`);
  return { number, date };
}

/** HTTP boundary: turns an unknown response body into the archive's rounds, newest first. */
export function parseArchive(raw: unknown): readonly ArchiveRound[] {
  const rounds =
    typeof raw === 'object' && raw !== null ? (raw as Record<string, unknown>)['rounds'] : null;
  if (!Array.isArray(rounds)) throw new Error('Archive: rounds must be an array');
  return rounds.map(parseArchiveRound);
}
