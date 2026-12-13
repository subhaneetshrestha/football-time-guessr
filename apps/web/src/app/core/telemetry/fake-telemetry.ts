import { ErrorContext, Telemetry, TelemetryEvent } from './telemetry';

/** A Telemetry for tests that records what it was given. */
export class FakeTelemetry extends Telemetry {
  readonly events: TelemetryEvent[] = [];
  readonly errors: { error: unknown; context: ErrorContext }[] = [];

  track(event: TelemetryEvent): void {
    this.events.push(event);
  }

  captureError(error: unknown, context: ErrorContext): void {
    this.errors.push({ error, context });
  }
}
