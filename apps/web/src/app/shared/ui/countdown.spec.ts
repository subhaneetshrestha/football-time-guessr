import { TestBed } from '@angular/core/testing';
import { Countdown, countdownColor } from './countdown';

describe('countdownColor', () => {
  it('runs green at full time, orange at half, red at zero', () => {
    expect(countdownColor(1)).toBe('color-mix(in oklch, var(--pitch) 100.0%, var(--corner-flag))');
    expect(countdownColor(0.5)).toBe('color-mix(in oklch, var(--pitch) 0.0%, var(--corner-flag))');
    expect(countdownColor(0)).toBe('color-mix(in oklch, var(--corner-flag) 0.0%, var(--red-card))');
  });

  it('blends between the stops', () => {
    expect(countdownColor(0.75)).toBe(
      'color-mix(in oklch, var(--pitch) 50.0%, var(--corner-flag))',
    );
    expect(countdownColor(0.25)).toBe(
      'color-mix(in oklch, var(--corner-flag) 50.0%, var(--red-card))',
    );
  });
});

describe('Countdown', () => {
  const render = async (remaining: number) => {
    const fixture = TestBed.createComponent(Countdown);
    fixture.componentRef.setInput('remaining', remaining);
    fixture.componentRef.setInput('total', 40_000);
    await fixture.whenStable();
    return (fixture.nativeElement as HTMLElement).querySelector('[role=timer]')!;
  };

  it('thumps from 10 seconds left, not before', async () => {
    expect((await render(10_500)).className).not.toContain('animate-thump');
    expect((await render(10_000)).className).toContain('animate-thump');
  });
});
