import { Telemetry } from './telemetry';

/** Used when no PostHog key is configured: sends nothing. */
export class NoopTelemetry extends Telemetry {
  track = (): void => undefined;
  captureError = (): void => undefined;
}
