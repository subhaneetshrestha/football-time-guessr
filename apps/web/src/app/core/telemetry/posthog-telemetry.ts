import { inject } from '@angular/core';
import type { PostHog } from 'posthog-js';
import { POSTHOG_CONFIG } from './posthog-config';
import { ErrorContext, Telemetry, TelemetryEvent } from './telemetry';

/** Sends events and errors to PostHog in cookieless mode. posthog-js loads after first paint. */
export class PostHogTelemetry extends Telemetry {
  private readonly client: Promise<PostHog> = this.load();

  private async load(): Promise<PostHog> {
    const { apiKey, apiHost } = inject(POSTHOG_CONFIG);
    const { default: posthog } = await import('posthog-js');
    posthog.init(apiKey, {
      api_host: apiHost,
      cookieless_mode: 'always',
      capture_pageview: 'history_change',
      autocapture: false,
      disable_session_recording: true,
      capture_exceptions: false,
    });
    posthog.register({ platform: 'web' });
    return posthog;
  }

  track(event: TelemetryEvent): void {
    void this.client.then((posthog) => posthog.capture(event.name, event.props));
  }

  captureError(error: unknown, context: ErrorContext): void {
    void this.client.then((posthog) => posthog.captureException(error, { ...context }));
  }
}
