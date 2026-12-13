import { Injectable, effect, signal } from '@angular/core';

export const PLAYED_ROUNDS_KEY = 'ftg.playedRounds';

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

@Injectable({ providedIn: 'root' })
export class PlayedRounds {
  private readonly numbers = signal<ReadonlySet<number>>(load());

  readonly played = this.numbers.asReadonly();

  record(round: number): void {
    this.numbers.update((numbers) => (numbers.has(round) ? numbers : new Set(numbers).add(round)));
  }

  private readonly persist = effect(() => save(this.numbers()));
}
