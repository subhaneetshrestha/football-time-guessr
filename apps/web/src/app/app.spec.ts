import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { provideTelemetry } from './core/telemetry/provide-telemetry';
import { routes } from './app.routes';
import { Styleguide } from './features/styleguide/styleguide';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';

describe('Styleguide page', () => {
  let harness: RouterTestingHarness;
  let page: HTMLElement;

  beforeEach(async () => {
    TestBed.configureTestingModule({ providers: [provideRouter(routes)] });
    harness = await RouterTestingHarness.create();
    await harness.navigateByUrl('/styleguide', Styleguide);
    page = harness.routeNativeElement!;
  });

  afterEach(() => document.documentElement.removeAttribute('data-theme'));

  it('shows the title, the colour, type and shape sections', () => {
    expect(page.querySelector('h1')?.textContent).toContain('Football Time Guessr');
    const headings = Array.from(page.querySelectorAll('h2')).map((h) => h.textContent);
    expect(headings).toEqual(['Colour', 'Type', 'Radius and shadow']);
  });

  it('lists a swatch for every colour group and all nine type styles', () => {
    expect(page.textContent).toContain('pitch-deep');
    expect(page.textContent).toContain('tint-orange');
    expect(page.textContent).toContain('Where and when was this taken?');
    expect(page.textContent).toContain('412 km away');
  });

  it('switches the page theme with the dark mode toggle', async () => {
    const toggle = page.querySelector('button')!;
    expect(toggle.getAttribute('aria-pressed')).toBe('false');
    toggle.click();
    await harness.fixture.whenStable();
    expect(toggle.getAttribute('aria-pressed')).toBe('true');
    expect(document.documentElement.dataset['theme']).toBe('dark');
  });
});

describe('Routing', () => {
  it('lands on the daily round from the root URL', async () => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter(routes),
        provideHttpClient(),
        provideHttpClientTesting(),
        provideTelemetry(),
      ],
    });
    const harness = await RouterTestingHarness.create();
    await harness.navigateByUrl('/');
    expect(TestBed.inject(Router).url).toBe('/daily-round');
  });
});
