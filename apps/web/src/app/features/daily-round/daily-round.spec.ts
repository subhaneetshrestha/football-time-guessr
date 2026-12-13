import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { FakeTelemetry } from '../../core/telemetry/fake-telemetry';
import { Telemetry } from '../../core/telemetry/telemetry';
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
  number: 7,
  date: '2026-12-12',
  timeline: { startYear: 1872, endYear: 2026 },
  photos: Array.from({ length: 10 }, (_, i) => photo(i + 1)),
};

describe('DailyRoundPage', () => {
  let telemetry: FakeTelemetry;
  beforeEach(() => (telemetry = new FakeTelemetry()));

  beforeEach(() => localStorage.clear());

  function setup(number?: string) {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
        provideRouter([]),
        { provide: Telemetry, useValue: telemetry },
      ],
    });
    const fixture = TestBed.createComponent(DailyRoundPage);
    if (number !== undefined) fixture.componentRef.setInput('number', number);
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
    expect(telemetry.events).toEqual([{ name: 'round_load_failed', props: { reason: 'server' } }]);

    click(el, 'Try again');
    await new Promise((resolve) => setTimeout(resolve));
    http.expectOne('http://localhost:8080/rounds/daily').flush(response);
    await fixture.whenStable();
    expect(telemetry.events.map((e) => e.name)).toEqual([
      'round_load_failed',
      'round_load_retried',
      'round_started',
    ]);
  });

  it('reports an unparseable round as invalid_response', async () => {
    const { fixture, http } = setup();
    http.expectOne('http://localhost:8080/rounds/daily').flush({ nope: true });
    await fixture.whenStable();
    expect(telemetry.events).toEqual([
      { name: 'round_load_failed', props: { reason: 'invalid_response' } },
    ]);
  });

  it('reports a dropped connection as network', async () => {
    const { fixture, http } = setup();
    http.expectOne('http://localhost:8080/rounds/daily').error(new ProgressEvent('error'));
    await fixture.whenStable();
    expect(telemetry.events).toEqual([{ name: 'round_load_failed', props: { reason: 'network' } }]);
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

  it('scores each photo, shows the running total, and sums them at full time', async () => {
    const { fixture, http, el } = setup();
    http.expectOne('http://localhost:8080/rounds/daily').flush(response);
    await fixture.whenStable();

    // Pin at 0,0 and the untouched slider (1949) against Kharkiv in 2001: nothing scores.
    dropPin(el);
    await fixture.whenStable();
    click(el, 'Lock in guess');
    await fixture.whenStable();
    expect(el.textContent).toContain('Location points0');
    expect(el.textContent).toContain('Year points0');
    expect(el.textContent).toContain('0 points');
    expect(el.textContent).toContain('Round total: 0');

    for (let i = 1; i < 10; i++) {
      click(el, 'Next photo');
      await fixture.whenStable();
      dropPin(el);
      await fixture.whenStable();
      click(el, 'Lock in guess');
      await fixture.whenStable();
    }
    click(el, 'Blow the final whistle');
    await fixture.whenStable();
    expect(el.textContent).toContain('0 / 10000');
    expect(el.querySelectorAll('app-full-time li')).toHaveLength(10);
  });

  it('reports opening the photo source, and only once it is a link', async () => {
    const { fixture, http, el } = setup();
    http.expectOne('http://localhost:8080/rounds/daily').flush(response);
    await fixture.whenStable();
    el.querySelector('figure a')!.dispatchEvent(new MouseEvent('click', { bubbles: true }));
    expect(telemetry.events.map((e) => e.name)).toEqual(['round_started']);

    dropPin(el);
    await fixture.whenStable();
    click(el, 'Lock in guess');
    await fixture.whenStable();
    el.querySelector('figure a')!.dispatchEvent(new MouseEvent('click', { bubbles: true }));
    expect(telemetry.events.at(-1)).toEqual({
      name: 'attribution_opened',
      props: { round_date: '2026-12-12', photo_index: 0 },
    });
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
    expect(telemetry.events[0]).toEqual({
      name: 'round_started',
      props: { round_date: '2026-12-12', photo_count: 10 },
    });
    const locked = telemetry.events.filter((e) => e.name === 'guess_locked_in');
    expect(locked.map((e) => e.props.photo_index)).toEqual([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(locked[0].props).toMatchObject({ round_date: '2026-12-12', seconds_left: 40 });
    expect(telemetry.events.at(-1)).toEqual({
      name: 'round_completed',
      props: { round_date: '2026-12-12', locked_in_count: 10, timed_out_count: 0 },
    });
  });

  async function playToFullTime(
    fixture: { whenStable(): Promise<unknown> },
    el: HTMLElement,
  ): Promise<void> {
    for (let i = 0; i < 10; i++) {
      dropPin(el);
      await fixture.whenStable();
      click(el, 'Lock in guess');
      await fixture.whenStable();
      click(el, i === 9 ? 'Blow the final whistle' : 'Next photo');
      await fixture.whenStable();
    }
  }

  describe('which round it loads', () => {
    it('loads today from /rounds/daily and shows its number, without a date', async () => {
      const { fixture, http, el } = setup();
      http.expectOne('http://localhost:8080/rounds/daily').flush(response);
      await fixture.whenStable();
      expect(el.querySelector('h1')!.textContent).toContain('Round #7');
      expect(el.textContent).not.toContain('Sat 12 Dec 2026');
    });

    it('loads a past round from /rounds/{n} and shows its number and date', async () => {
      const { fixture, http, el } = setup('7');
      http.expectOne('http://localhost:8080/rounds/7').flush(response);
      await fixture.whenStable();
      expect(el.querySelector('header')!.textContent).toContain('Round #7');
      expect(el.querySelector('header')!.textContent).toContain('Sat 12 Dec 2026');
      expect(el.textContent).toContain('Photo 1 of 10');
    });

    it('loads the new round when the number changes', async () => {
      const { fixture, http } = setup('7');
      http.expectOne('http://localhost:8080/rounds/7').flush(response);
      await fixture.whenStable();
      fixture.componentRef.setInput('number', '8');
      await new Promise((resolve) => setTimeout(resolve));
      http.expectOne('http://localhost:8080/rounds/8').flush({ ...response, number: 8 });
      await fixture.whenStable();
      expect((fixture.nativeElement as HTMLElement).querySelector('header')!.textContent).toContain(
        'Round #8',
      );
    });

    it('shows round not found on a 404, with a link to the archive and no load failure', async () => {
      const { fixture, http, el } = setup('99');
      http
        .expectOne('http://localhost:8080/rounds/99')
        .flush({ error: 'round not found' }, { status: 404, statusText: 'Not Found' });
      await fixture.whenStable();
      expect(el.textContent).toContain('Round not found');
      expect(el.querySelector('[role=alert]')).toBeNull();
      expect(el.querySelector<HTMLAnchorElement>('a[href="/archive"]')).not.toBeNull();
      expect(telemetry.events).toEqual([]);
    });

    it('shows round not found for a bad number without calling the API', async () => {
      const { fixture, http, el } = setup('abc');
      await fixture.whenStable();
      http.expectNone(() => true);
      expect(el.textContent).toContain('Round not found');
    });

    it('still shows the generic error for a server failure on a past round', async () => {
      const { fixture, http, el } = setup('7');
      http
        .expectOne('http://localhost:8080/rounds/7')
        .flush('nope', { status: 500, statusText: 'x' });
      await fixture.whenStable();
      expect(el.querySelector('[role=alert]')).not.toBeNull();
      expect(el.textContent).not.toContain('Round not found');
    });
  });

  describe('at full time', () => {
    it('records a daily round as played and offers the archive', async () => {
      const { fixture, http, el } = setup();
      http.expectOne('http://localhost:8080/rounds/daily').flush(response);
      await fixture.whenStable();
      expect(JSON.parse(localStorage.getItem('ftg.playedRounds') ?? '[]')).toEqual([]);
      await playToFullTime(fixture, el);
      TestBed.tick();
      expect(JSON.parse(localStorage.getItem('ftg.playedRounds')!)).toEqual([7]);
      expect(el.querySelector('a[href="/archive"]')!.textContent).toContain('Play past rounds');
      expect(el.querySelector('a[href="/daily-round"]')).toBeNull();
    });

    it('records a past round as played and also offers today', async () => {
      const { fixture, http, el } = setup('7');
      http.expectOne('http://localhost:8080/rounds/7').flush(response);
      await fixture.whenStable();
      await playToFullTime(fixture, el);
      TestBed.tick();
      expect(JSON.parse(localStorage.getItem('ftg.playedRounds')!)).toEqual([7]);
      expect(el.querySelector('a[href="/daily-round"]')!.textContent).toContain("Today's round");
    });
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
      expect(telemetry.events.slice(1)).toEqual([
        {
          name: 'guess_timed_out',
          props: { round_date: '2026-12-12', photo_index: 0, had_pin: true },
        },
      ]);

      await elapse(60_000);
      expect(el.textContent).toContain('Photo 1 of 10');

      click(el, 'Next photo');
      await elapse(0);
      expect(el.textContent).toContain('Photo 2 of 10');
      expect(timer(el)?.getAttribute('aria-label')).toBe('40 seconds left');
    });

    it('counts timeouts and lock-ins in round_completed, and had_pin is false without a pin', async () => {
      const { el } = await loaded();
      await elapse(40_000);
      expect(telemetry.events[1].props).toMatchObject({ photo_index: 0, had_pin: false });
      for (let i = 0; i < 10; i++) {
        if (i > 0) {
          dropPin(el);
          await elapse(0);
          click(el, 'Lock in guess');
          await elapse(0);
        }
        click(el, i === 9 ? 'Blow the final whistle' : 'Next photo');
        await elapse(0);
      }
      expect(telemetry.events.at(-1)).toEqual({
        name: 'round_completed',
        props: { round_date: '2026-12-12', locked_in_count: 9, timed_out_count: 1 },
      });
    });

    it('reports the seconds left when the player locks in', async () => {
      const { el } = await loaded();
      dropPin(el);
      await elapse(15_000);
      click(el, 'Lock in guess');
      await elapse(0);
      expect(telemetry.events[1]).toEqual({
        name: 'guess_locked_in',
        props: { round_date: '2026-12-12', photo_index: 0, seconds_left: 25 },
      });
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
