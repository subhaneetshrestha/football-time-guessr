import { InjectionToken, isDevMode } from '@angular/core';

export interface PostHogConfig {
  /** The public project key (`phc_...`). It can only send events. Empty switches telemetry off. */
  readonly apiKey: string;
  readonly apiHost: string;
}

export const POSTHOG_CONFIG = new InjectionToken<PostHogConfig>('POSTHOG_CONFIG', {
  providedIn: 'root',
  // `ng serve` and tests run in dev mode and send nothing, so only production builds reach PostHog.
  factory: () => ({
    apiKey: isDevMode() ? '' : 'phc_o3tJqYx5JGXkSS2WkAaVERV7cRhttpTVFM9Z68Nz6Uii',
    apiHost: 'https://eu.i.posthog.com',
  }),
});
