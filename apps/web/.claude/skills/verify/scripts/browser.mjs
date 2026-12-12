// Drive the Edge instance started by verify-web.ps1 for one run.
//
// Usage (from the repo root):
//   node apps/web/.claude/skills/verify/scripts/browser.mjs <command> --run <id> [options]
//
// Commands:
//   goto <path>                            open baseUrl + path, wait for Angular to render,
//                                          print the title, final URL, and any console errors
//   snapshot [--out <file>]                print the ARIA snapshot of the page, optionally save it
//   screenshot --out <file>                full-page PNG
//   click --role <role> --name <name>      click the element with that accessible role and name
//   fill --role <role> --name <name> --value <text>
//   url                                    print the current URL
//
// Exit code 1 on any failure, with the reason on stderr.

import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright-core';

const appDir = resolve(dirname(fileURLToPath(import.meta.url)), '../../../..');

function parseArgs(argv) {
  const [command, ...rest] = argv;
  const opts = { _: [] };
  for (let i = 0; i < rest.length; i++) {
    if (rest[i].startsWith('--')) opts[rest[i].slice(2)] = rest[++i];
    else opts._.push(rest[i]);
  }
  return { command, opts };
}

function required(opts, key) {
  if (opts[key] === undefined) throw new Error(`missing --${key}`);
  return opts[key];
}

function loadState(runId) {
  if (!/^[A-Za-z0-9_-]+$/.test(runId)) throw new Error(`bad --run '${runId}'`);
  const file = join(appDir, '.verify', 'runs', runId, 'state.json');
  try {
    return JSON.parse(readFileSync(file, 'utf8'));
  } catch {
    throw new Error(`no run '${runId}' (${file}); run verify-web.ps1 launch first`);
  }
}

async function main() {
  const { command, opts } = parseArgs(process.argv.slice(2));
  const state = loadState(required(opts, 'run'));
  const browser = await chromium.connectOverCDP(`http://127.0.0.1:${state.cdpPort}`);
  try {
    const context = browser.contexts()[0];
    const page = context.pages()[0] ?? (await context.newPage());

    switch (command) {
      case 'goto': {
        const errors = [];
        page.on('console', (m) => m.type() === 'error' && errors.push(m.text()));
        page.on('pageerror', (e) => errors.push(e.message));
        await page.goto(new URL(opts._[0] ?? '/', state.baseUrl).href, { waitUntil: 'load' });
        await page.waitForFunction(
          () => document.querySelector('app-root')?.children.length > 0,
          null,
          {
            timeout: 15000,
          },
        );
        console.log(`TITLE ${await page.title()}`);
        console.log(`URL ${page.url()}`);
        console.log(
          errors.length
            ? errors.map((e) => `CONSOLE_ERROR ${e}`).join('\n')
            : 'CONSOLE_ERRORS none',
        );
        break;
      }
      case 'snapshot': {
        const snap = await page.locator('body').ariaSnapshot();
        if (opts.out) write(opts.out, snap);
        console.log(snap);
        break;
      }
      case 'screenshot': {
        const out = required(opts, 'out');
        mkdirSync(dirname(resolve(out)), { recursive: true });
        await page.screenshot({ path: out, fullPage: true });
        console.log(`SAVED ${resolve(out)}`);
        break;
      }
      case 'click':
        await page
          .getByRole(required(opts, 'role'), { name: required(opts, 'name'), exact: true })
          .click();
        console.log(`CLICKED ${opts.role} "${opts.name}" -> ${page.url()}`);
        break;
      case 'fill':
        await page
          .getByRole(required(opts, 'role'), { name: required(opts, 'name'), exact: true })
          .fill(required(opts, 'value'));
        console.log(`FILLED ${opts.role} "${opts.name}"`);
        break;
      case 'url':
        console.log(page.url());
        break;
      default:
        throw new Error(`unknown command '${command}'`);
    }
  } finally {
    // Disconnects only; the run's Edge keeps running until verify-web.ps1 stop.
    await browser.close();
  }
}

function write(file, text) {
  mkdirSync(dirname(resolve(file)), { recursive: true });
  writeFileSync(file, text);
}

main().catch((err) => {
  console.error(`ERROR ${err.message}`);
  process.exit(1);
});
