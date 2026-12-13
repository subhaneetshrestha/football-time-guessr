import {
  EnvironmentProviders,
  ErrorHandler,
  Injectable,
  inject,
  makeEnvironmentProviders,
} from '@angular/core';
import { NoopTelemetry } from './noop-telemetry';
import { POSTHOG_CONFIG } from './posthog-config';
import { PostHogTelemetry } from './posthog-telemetry';
import { Telemetry } from './telemetry';

/** Reports uncaught errors to telemetry, and still logs them to the console. */
@Injectable()
export class TelemetryErrorHandler implements ErrorHandler {
  private readonly telemetry = inject(Telemetry);

  handleError(error: unknown): void {
    this.telemetry.captureError(error, { source: 'angular' });
    console.error(error);
  }
}

/** Provides Telemetry (PostHog when a key is configured, else a no-op) and the error handler. */
export function provideTelemetry(): EnvironmentProviders {
  return makeEnvironmentProviders([
    {
      provide: Telemetry,
      useFactory: () =>
        inject(POSTHOG_CONFIG).apiKey ? new PostHogTelemetry() : new NoopTelemetry(),
    },
    { provide: ErrorHandler, useClass: TelemetryErrorHandler },
  ]);
}
