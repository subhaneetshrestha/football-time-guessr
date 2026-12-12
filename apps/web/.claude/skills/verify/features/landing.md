# Landing page

The landing page is what a user sees at the site root. It is still the Angular starter page: a `Hello, web` heading, a confirmation line, and links out to Angular resources. Replace this file when the real home screen lands.

## Sub-features

- `landing-render` shows the `Hello, web` heading with no console errors.
- `landing-links` lists the outbound resource and social links.

## How to get to it (user POV)

- Open the site root, `/`.

## Driving it with browser.mjs

Preconditions:

- `verify-web.ps1 doctor -RunId <id>` reports all `OK`.
- `$B = 'apps/web/.claude/skills/verify/scripts/browser.mjs'` and `$ev = 'apps/web/.verify/evidence/<id>'` are set.

- **Open the page.** Run `node $B goto / --run <id>`. It prints `TITLE Web`, the run's base URL, and `CONSOLE_ERRORS none`.
- **Check the content.** Run `node $B snapshot --run <id> --out "$ev/landing.aria.yml"`. The snapshot has `main` containing `heading "Hello, web" [level=1]` and the paragraph `Congratulations! Your app is running.`
- **Check the links.** In the same snapshot, find the links `Explore the Docs`, `Learn with Tutorials`, `Prompt and best practices for AI`, `CLI Docs`, `Angular Language Service`, `Angular DevTools`, `Github`, `X`, and `Youtube`, each with an `https://` `/url`.
- **Proof.** Run `node $B screenshot --run <id> --out "$ev/landing.png"`. The image shows the Angular logo, `Hello, web`, and the link column.

## Gotchas

- Every link goes to an external site. Clicking one leaves the app and needs internet access, so check its `/url` in the snapshot instead.
- The tab title is `Web` (from `src/index.html`), not the product name.
- `goto` waits for `<app-root>` to have children. A blank screenshot after a successful `goto` points to a CSS or render issue, not a load timing issue.
