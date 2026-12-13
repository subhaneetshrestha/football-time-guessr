import { Injectable, effect, signal } from '@angular/core';

export const PLAYED_ROUNDS_KEY = 'ftg.playedRounds';

/** Reads the stored round numbers; missing, corrupt or unavailable storage reads as empty. */
function load(): ReadonlySet<number> {
  try {
    const parsed: unknown = JSON.parse(localStorage.getItem(PLAYED_ROUNDS_KEY) ?? '[]');
    if (!Array.isArray(parsed)) return new Set();
    return new Set(parsed.filter((n): n is number => Number.isInteger(n) && n >= 1));
  } catch {
    return new Set();
  }
}

function save(numbers: ReadonlySet<number>): void {
  try {
    localStorage.setItem(PLAYED_ROUNDS_KEY, JSON.stringify([...numbers]));
  } catch {
    // Storage is full or blocked: the marker just won't survive a reload.
  }
}

/** Which rounds this browser has played to full time, remembered in localStorage. */
@Injectable({ providedIn: 'root' })
export class PlayedRounds {
  private readonly numbers = signal<ReadonlySet<number>>(load());

  readonly played = this.numbers.asReadonly();

  record(round: number): void {
    this.numbers.update((numbers) => (numbers.has(round) ? numbers : new Set(numbers).add(round)));
  }

  /** Writes to storage, which leaves Angular, so it is an effect. */
  private readonly persist = effect(() => save(this.numbers()));
}
