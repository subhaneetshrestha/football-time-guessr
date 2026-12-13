import { ErrorHandler } from '@angular/core';
import { HttpClient, provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { withInterceptors } from '@angular/common/http';
import { FakeTelemetry } from './fake-telemetry';
import { NoopTelemetry } from './noop-telemetry';
import { POSTHOG_CONFIG } from './posthog-config';
import { PostHogTelemetry } from './posthog-telemetry';
import { provideTelemetry } from './provide-telemetry';
import { Telemetry } from './telemetry';
import { telemetryInterceptor } from './telemetry-interceptor';

describe('telemetry', () => {
  it('uses the no-op implementation when no key is configured', () => {
    TestBed.configureTestingModule({ providers: [provideTelemetry()] });
    expect(TestBed.inject(Telemetry)).toBeInstanceOf(NoopTelemetry);
  });

  it('uses PostHog when a key is configured', () => {
    TestBed.configureTestingModule({
      providers: [
        provideTelemetry(),
        { provide: POSTHOG_CONFIG, useValue: { apiKey: 'phc_x', apiHost: 'https://h.test' } },
      ],
    });
    expect(TestBed.inject(Telemetry)).toBeInstanceOf(PostHogTelemetry);
  });

  it('forwards uncaught errors with source angular and still logs them', () => {
    const fake = new FakeTelemetry();
    TestBed.configureTestingModule({
      providers: [provideTelemetry(), { provide: Telemetry, useValue: fake }],
    });
    const log = vi.spyOn(console, 'error').mockImplementation(() => undefined);
    const boom = new Error('boom');
    TestBed.inject(ErrorHandler).handleError(boom);
    expect(fake.errors).toEqual([{ error: boom, context: { source: 'angular' } }]);
    expect(log).toHaveBeenCalledWith(boom);
    log.mockRestore();
  });

  describe('HTTP interceptor', () => {
    function setup() {
      const fake = new FakeTelemetry();
      TestBed.configureTestingModule({
        providers: [
          provideHttpClient(withInterceptors([telemetryInterceptor])),
          provideHttpClientTesting(),
          { provide: Telemetry, useValue: fake },
        ],
      });
      return { fake, http: TestBed.inject(HttpClient), ctl: TestBed.inject(HttpTestingController) };
    }

    it('reports a 500 with its request id and no query string', () => {
      const { fake, http, ctl } = setup();
      http.get('http://api.test/rounds/daily?secret=1').subscribe({ error: () => undefined });
      ctl
        .expectOne('http://api.test/rounds/daily?secret=1')
        .flush('x', { status: 500, statusText: 'x', headers: { 'X-Request-Id': 'abc123' } });
      expect(fake.errors).toHaveLength(1);
      expect(fake.errors[0].context).toEqual({
        source: 'http',
        method: 'GET',
        path: '/rounds/daily',
        status: 500,
        request_id: 'abc123',
      });
    });

    it('reports a network failure as status 0', () => {
      const { fake, http, ctl } = setup();
      http.get('http://api.test/x').subscribe({ error: () => undefined });
      ctl.expectOne('http://api.test/x').error(new ProgressEvent('error'));
      expect(fake.errors[0].context).toMatchObject({ status: 0, request_id: null });
    });

    it('reports nothing for a successful response', () => {
      const { fake, http, ctl } = setup();
      http.get('http://api.test/x').subscribe();
      ctl.expectOne('http://api.test/x').flush({});
      expect(fake.errors).toEqual([]);
    });
  });
});
