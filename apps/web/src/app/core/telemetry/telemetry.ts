/** The product events, mirroring the table in docs/telemetry.md. Add a row there first. */
export type TelemetryEvent =
  | { readonly name: 'round_started'; readonly props: { round_date: string; photo_count: number } }
  | {
      readonly name: 'round_load_failed';
      readonly props: { reason: 'network' | 'server' | 'invalid_response' };
    }
  | { readonly name: 'round_load_retried'; readonly props?: undefined }
  | {
      readonly name: 'guess_locked_in';
      readonly props: { round_date: string; photo_index: number; seconds_left: number };
    }
  | {
      readonly name: 'guess_timed_out';
      readonly props: { round_date: string; photo_index: number; had_pin: boolean };
    }
  | {
      readonly name: 'photo_zoomed';
      readonly props: { round_date: string; photo_index: number };
    }
  | {
      readonly name: 'attribution_opened';
      readonly props: { round_date: string; photo_index: number };
    }
  | {
      readonly name: 'round_completed';
      readonly props: { round_date: string; locked_in_count: number; timed_out_count: number };
    };

/** Where an error was caught: the `source` property on the `$exception` event. */
export type ErrorContext =
  | { readonly source: 'angular' }
  | {
      readonly source: 'http';
      readonly method: string;
      /** The request path without its query string. */
      readonly path: string;
      /** The HTTP status, or 0 when no response arrived. */
      readonly status: number;
      /** The API's X-Request-Id response header, or null when absent. */
      readonly request_id: string | null;
    };

/** Anonymous analytics and error reporting. See docs/telemetry.md. */
export abstract class Telemetry {
  abstract track(event: TelemetryEvent): void;
  abstract captureError(error: unknown, context: ErrorContext): void;
}
