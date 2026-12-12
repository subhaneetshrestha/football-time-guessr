import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { DailyRoundPage } from './daily-round';

function photo(n: number) {
  return {
    id: `Q${n}`,
    imageUrl: `https://img.test/${n}.jpg`,
    takenAt: `${2000 + n}-06-13`,
    datePrecision: 'day',
    title: `Secret title ${n}`,
    description: `Secret description ${n}`,
    location: { lat: 49.98, lng: 36.26, name: `Venue ${n}` },
    difficulty: 'easy',
    attribution: {
      artist: `Artist ${n}`,
      license: 'CC BY-SA 3.0',
      sourceUrl: `https://commons.test/${n}`,
    },
  };
}

const response = {
  date: '2026-12-12',
  timeline: { startYear: 1872, endYear: 2026 },
  photos: Array.from({ length: 10 }, (_, i) => photo(i + 1)),
};

describe('DailyRoundPage', () => {
  function setup() {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    const fixture = TestBed.createComponent(DailyRoundPage);
    fixture.detectChanges();
    const http = TestBed.inject(HttpTestingController);
    return { fixture, http, el: fixture.nativeElement as HTMLElement };
  }
  const click = (el: HTMLElement, name: string) =>
    Array.from(el.querySelectorAll('button'))
      .find((b) => b.textContent?.trim() === name)!
      .click();
  const button = (el: HTMLElement, name: string) =>
    Array.from(el.querySelectorAll('button')).find((b) => b.textContent?.trim() === name)!;
  const dropPin = (el: HTMLElement) =>
    el
      .querySelector('[role=application]')!
      .dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true }));

  it('shows a loading state, then photo 1 with its attribution', async () => {
    const { fixture, http, el } = setup();
    expect(el.textContent).toContain('Warming up the pitch');
    http.expectOne('http://localhost:8080/rounds/daily').flush(response);
    await fixture.whenStable();

    expect(el.querySelector('img')!.getAttribute('src')).toBe('https://img.test/1.jpg');
    expect(el.textContent).toContain('Photo 1 of 10');
    expect(el.textContent).toContain('Artist 1');
    expect(el.querySelector('a[href]')).toBeNull();
  });

  it('shows an error with a retry when the request fails', async () => {
    const { fixture, http, el } = setup();
    http
      .expectOne('http://localhost:8080/rounds/daily')
      .flush('nope', { status: 500, statusText: 'x' });
    await fixture.whenStable();
    expect(el.querySelector('[role=alert]')).not.toBeNull();
  });

  it('shows the error state when a photo date is not a real day', async () => {
    const { fixture, http, el } = setup();
    http
      .expectOne('http://localhost:8080/rounds/daily')
      .flush({ ...response, photos: [{ ...photo(1), takenAt: '2001-02-30' }] });
    await fixture.whenStable();
    expect(el.querySelector('[role=alert]')).not.toBeNull();
  });

  it('keeps the title hidden until lock-in, then reveals and advances', async () => {
    const { fixture, http, el } = setup();
    http.expectOne('http://localhost:8080/rounds/daily').flush(response);
    await fixture.whenStable();
    expect(el.textContent).not.toContain('Secret title 1');
    expect(el.textContent).not.toContain('Venue 1');
    expect(button(el, 'Lock in guess').disabled).toBe(true);

    dropPin(el);
    await fixture.whenStable();
    expect(button(el, 'Lock in guess').disabled).toBe(false);
    click(el, 'Lock in guess');
    await fixture.whenStable();
    expect(el.textContent).toContain('Secret title 1');
    expect(el.textContent).toContain('Secret description 1');
    expect(el.textContent).toContain('2001 at Venue 1');
    expect(el.querySelector<HTMLAnchorElement>('a[href]')!.href).toBe('https://commons.test/1');

    click(el, 'Next photo');
    await fixture.whenStable();
    expect(el.textContent).toContain('Photo 2 of 10');
    expect(el.textContent).not.toContain('Secret title 2');
  });

  it('ends on full time after the tenth photo', async () => {
    const { fixture, http, el } = setup();
    http.expectOne('http://localhost:8080/rounds/daily').flush(response);
    await fixture.whenStable();
    for (let i = 0; i < 10; i++) {
      dropPin(el);
      await fixture.whenStable();
      click(el, 'Lock in guess');
      await fixture.whenStable();
      click(el, i === 9 ? 'Blow the final whistle' : 'Next photo');
      await fixture.whenStable();
    }
    expect(el.querySelector('h2')!.textContent).toContain('Full time');
  });

  describe('the 40-second timer', () => {
    beforeEach(() => vi.useFakeTimers());
    afterEach(() => vi.useRealTimers());

    async function loaded() {
      const ctx = setup();
      ctx.http.expectOne('http://localhost:8080/rounds/daily').flush(response);
      await vi.advanceTimersByTimeAsync(0);
      return ctx;
    }
    const timer = (el: HTMLElement) => el.querySelector('[role=timer]');
    /** Let time pass, then let Angular's scheduled render run before asserting. */
    const elapse = async (ms: number) => {
      await vi.advanceTimersByTimeAsync(ms);
      await vi.advanceTimersByTimeAsync(20);
    };

    it('counts down from 40 seconds', async () => {
      const { el } = await loaded();
      expect(timer(el)?.getAttribute('aria-label')).toBe('40 seconds left');
      await elapse(15_000);
      expect(timer(el)?.getAttribute('aria-label')).toBe('25 seconds left');
    });

    it('times out: the guess locks, the answer shows, and Next is needed to move on', async () => {
      const { el } = await loaded();
      dropPin(el);
      await elapse(40_000);

      expect(el.textContent).toContain("Time's up");
      expect(el.textContent).toContain('Secret title 1');
      expect(timer(el)).toBeNull();
      expect(button(el, 'Lock in guess')).toBeUndefined();
      expect(el.querySelector<HTMLAnchorElement>('a[href]')!.href).toBe('https://commons.test/1');

      await elapse(60_000);
      expect(el.textContent).toContain('Photo 1 of 10');

      click(el, 'Next photo');
      await elapse(0);
      expect(el.textContent).toContain('Photo 2 of 10');
      expect(timer(el)?.getAttribute('aria-label')).toBe('40 seconds left');
    });

    it('stops the clock once the guess is locked in', async () => {
      const { el } = await loaded();
      dropPin(el);
      await elapse(5_000);
      click(el, 'Lock in guess');
      await elapse(60_000);
      expect(el.textContent).toContain('The answer');
      expect(el.textContent).not.toContain("Time's up");
    });
  });
});
