import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { tap } from 'rxjs';
import { Telemetry } from './telemetry';

/** Reports failed API calls (non-2xx, or status 0 for no response) with the server's request id. */
export const telemetryInterceptor: HttpInterceptorFn = (req, next) => {
  const telemetry = inject(Telemetry);
  return next(req).pipe(
    tap({
      error: (error: unknown) => {
        if (!(error instanceof HttpErrorResponse)) return;
        telemetry.captureError(error, {
          source: 'http',
          method: req.method,
          path: new URL(req.urlWithParams, 'http://placeholder').pathname,
          status: error.status,
          request_id: error.headers.get('X-Request-Id'),
        });
      },
    }),
  );
};
