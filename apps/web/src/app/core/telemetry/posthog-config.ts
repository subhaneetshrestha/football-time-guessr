import { InjectionToken } from '@angular/core';

export interface PostHogConfig {
  /** The public project key (`phc_...`). Empty switches telemetry off. */
  readonly apiKey: string;
  readonly apiHost: string;
}

export const POSTHOG_CONFIG = new InjectionToken<PostHogConfig>('POSTHOG_CONFIG', {
  providedIn: 'root',
  factory: () => ({ apiKey: '', apiHost: 'https://eu.i.posthog.com' }),
});
