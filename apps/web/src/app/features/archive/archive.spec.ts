import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { PLAYED_ROUNDS_KEY } from '../../core/played-rounds';
import { ArchivePage } from './archive';
import { parseArchive } from './archive.model';

const URL = 'http://localhost:8080/rounds/archive';

describe('ArchivePage', () => {
  beforeEach(() => localStorage.clear());

  function setup() {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([])],
    });
    const fixture = TestBed.createComponent(ArchivePage);
    fixture.detectChanges();
    const http = TestBed.inject(HttpTestingController);
    return { fixture, http, el: fixture.nativeElement as HTMLElement };
  }
  const items = (el: HTMLElement) => Array.from(el.querySelectorAll('ul li a'));

  it('shows a loading state, then the rounds as links, newest first', async () => {
    const { fixture, http, el } = setup();
    expect(el.textContent).toContain('Fetching the fixtures');
    http.expectOne(URL).flush({
      rounds: [
        { number: 12, date: '2026-12-25' },
        { number: 11, date: '2026-12-24' },
        { number: 2, date: '2026-12-15' },
      ],
    });
    await fixture.whenStable();

    const links = items(el);
    expect(links.map((a) => a.textContent?.replace(/\s+/g, ' ').trim())).toEqual([
      '#12 · Fri 25 Dec 2026',
      '#11 · Thu 24 Dec 2026',
      '#2 · Tue 15 Dec 2026',
    ]);
    expect(links.map((a) => a.getAttribute('href'))).toEqual([
      '/archive/12',
      '/archive/11',
      '/archive/2',
    ]);
    expect(el.textContent).not.toContain('Played');
  });

  it('marks the rounds this browser has played, in text', async () => {
    localStorage.setItem(PLAYED_ROUNDS_KEY, '[11]');
    const { fixture, http, el } = setup();
    http.expectOne(URL).flush({
      rounds: [
        { number: 12, date: '2026-12-25' },
        { number: 11, date: '2026-12-24' },
      ],
    });
    await fixture.whenStable();

    const [first, second] = items(el);
    expect(first.textContent).not.toContain('Played');
    expect(second.textContent).toContain('✓ Played');
  });

  it('shows the empty state with a link to today', async () => {
    const { fixture, http, el } = setup();
    http.expectOne(URL).flush({ rounds: [] });
    await fixture.whenStable();

    expect(el.textContent).toContain(
      'No past rounds yet. The archive starts once round #1 is over.',
    );
    expect(el.querySelector('ul')).toBeNull();
    expect(el.querySelectorAll('main a[href="/daily-round"]').length).toBe(1);
  });

  it('shows an error with a retry when the request fails', async () => {
    const { fixture, http, el } = setup();
    http.expectOne(URL).flush('nope', { status: 500, statusText: 'x' });
    await fixture.whenStable();
    expect(el.querySelector('[role=alert]')).not.toBeNull();

    Array.from(el.querySelectorAll('button'))
      .find((b) => b.textContent?.trim() === 'Try again')!
      .click();
    await new Promise((resolve) => setTimeout(resolve));
    http.expectOne(URL).flush({ rounds: [{ number: 1, date: '2026-12-14' }] });
    await fixture.whenStable();
    expect(items(el).length).toBe(1);
  });

  it('shows the error state when the body is malformed', async () => {
    const { fixture, http, el } = setup();
    http.expectOne(URL).flush({ rounds: [{ number: 'x', date: '2026-12-14' }] });
    await fixture.whenStable();
    expect(el.querySelector('[role=alert]')).not.toBeNull();
  });

  it('links back to today from the header', async () => {
    const { fixture, http, el } = setup();
    http.expectOne(URL).flush({ rounds: [{ number: 1, date: '2026-12-14' }] });
    await fixture.whenStable();
    expect(el.querySelector('header a[href="/daily-round"]')).not.toBeNull();
  });
});

describe('parseArchive', () => {
  it('rejects a body without rounds', () => {
    expect(() => parseArchive({})).toThrow(/rounds/);
  });
});
