#!/usr/bin/env node
// Downloads the design-system fonts and bundles them into both apps, so neither
// app requests Google Fonts at runtime. Needs network. Rerun to refresh; the
// output is identical for the same upstream. Not run in CI.
//
//   node design/scripts/fetch-fonts.mjs
//
// Mobile gets one static .ttf per family and weight (Flutter needs static files).
// Web gets latin and latin-ext woff2 subsets plus a generated src/fonts.css.
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

// Family names must match design/tokens.json type.families.
const FAMILIES = [
  { name: 'Lilita One', weights: [400], ofl: 'lilitaone' },
  { name: 'Fredoka', weights: [400, 500, 600, 700], ofl: 'fredoka' },
  { name: 'Nunito', weights: [500, 600, 700, 800], ofl: 'nunito' },
];
const WEB_SUBSETS = ['latin', 'latin-ext'];

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const mobileDir = join(root, 'apps/mobile/assets/fonts');
const webFontsDir = join(root, 'apps/web/public/fonts');
const webCssPath = join(root, 'apps/web/src/fonts.css');

const CHROME_UA =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36';

const cssUrl = () =>
  'https://fonts.googleapis.com/css2?' +
  FAMILIES.map(
    (f) =>
      `family=${f.name.replaceAll(' ', '+')}` +
      (f.weights.length > 1 ? `:wght@${f.weights.join(';')}` : ''),
  ).join('&') +
  '&display=swap';

const get = async (url, headers, as = 'text') => {
  const res = await fetch(url, { headers });
  if (!res.ok) throw new Error(`${url}: HTTP ${res.status}`);
  return as === 'text' ? res.text() : Buffer.from(await res.arrayBuffer());
};

// An empty User-Agent makes Google serve static .ttf; a browser UA gets woff2 subsets.
const fetchCss = (ua) => get(cssUrl(), { 'User-Agent': ua });

const parseFaces = (css) =>
  [...css.matchAll(/(?:\/\*\s*([\w-]+)\s*\*\/\s*)?@font-face\s*\{([^}]*)\}/g)].map(
    ([, subset, body]) => {
      const prop = (p) => body.match(new RegExp(`${p}:\\s*([^;]+);`))?.[1].trim();
      return {
        subset,
        family: prop('font-family').replaceAll("'", ''),
        weight: Number(prop('font-weight')),
        url: body.match(/url\(([^)]+)\)/)[1],
        range: prop('unicode-range'),
      };
    },
  );

// Wrap the way Prettier does (width 100, 4-space continuation) so the output needs no reformat.
const wrapRange = (range) => {
  const lines = [''];
  for (const item of range.split(/,\s*/)) {
    const cur = lines.at(-1);
    if (cur && 4 + cur.length + item.length + 2 > 100) lines.push(item);
    else lines[lines.length - 1] = cur ? `${cur}, ${item}` : item;
  }
  return '\n' + lines.map((l, i) => `    ${l}${i < lines.length - 1 ? ',' : ';'}`).join('\n');
};

const kebab = (s) => s.toLowerCase().replaceAll(' ', '-');
const pascal = (s) => s.replaceAll(' ', '');
const write = async (dir, name, data) => {
  await mkdir(dir, { recursive: true });
  await writeFile(join(dir, name), data);
  return data.length;
};

const bytes = { mobile: 0, web: 0 };
const downloaded = new Map();
const download = async (url) => {
  if (!downloaded.has(url)) downloaded.set(url, await get(url, {}, 'buffer'));
  return downloaded.get(url);
};

// Mobile: static ttf per family and weight.
const ttfFaces = parseFaces(await fetchCss(''));
for (const { name, weights } of FAMILIES) {
  for (const weight of weights) {
    const face = ttfFaces.find((f) => f.family === name && f.weight === weight);
    if (!face) throw new Error(`no ttf for ${name} ${weight}`);
    bytes.mobile += await write(
      mobileDir,
      `${pascal(name)}-${weight}.ttf`,
      await download(face.url),
    );
  }
}

// Web: latin and latin-ext woff2. Variable families share one file across weights,
// so group by file and emit one @font-face with a weight range.
const woffFaces = parseFaces(await fetchCss(CHROME_UA)).filter((f) =>
  WEB_SUBSETS.includes(f.subset),
);
const rules = [];
for (const { name, weights } of FAMILIES) {
  for (const subset of WEB_SUBSETS) {
    const faces = woffFaces.filter(
      (f) => f.family === name && f.subset === subset && weights.includes(f.weight),
    );
    if (faces.length !== weights.length) throw new Error(`missing woff2 for ${name} ${subset}`);
    const byUrl = Map.groupBy(faces, (f) => f.url);
    for (const [url, group] of byUrl) {
      const ws = group.map((f) => f.weight);
      const lo = Math.min(...ws);
      const hi = Math.max(...ws);
      const suffix = byUrl.size > 1 ? `-${lo}` : '';
      const file = `${kebab(name)}-${subset}${suffix}.woff2`;
      bytes.web += await write(webFontsDir, file, await download(url));
      rules.push(
        [
          '@font-face {',
          `  font-family: '${name}';`,
          '  font-style: normal;',
          `  font-weight: ${lo === hi ? lo : `${lo} ${hi}`};`,
          '  font-display: swap;',
          `  src: url('/fonts/${file}') format('woff2');`,
          `  unicode-range:${wrapRange(group[0].range)}`,
          '}',
        ].join('\n'),
      );
    }
  }
}
await mkdir(dirname(webCssPath), { recursive: true });
await writeFile(
  webCssPath,
  `/* Generated by design/scripts/fetch-fonts.mjs. Do not edit; rerun the script. */\n\n${rules.join('\n\n')}\n`,
);

// Licences (OFL) travel with the fonts.
for (const { name, ofl } of FAMILIES) {
  const text = await get(
    `https://raw.githubusercontent.com/google/fonts/main/ofl/${ofl}/OFL.txt`,
    {},
  );
  bytes.mobile += await write(mobileDir, `OFL-${ofl}.txt`, text);
  bytes.web += await write(webFontsDir, `OFL-${ofl}.txt`, text);
}

console.log(`mobile: ${bytes.mobile} bytes in ${mobileDir}`);
console.log(`web: ${bytes.web} bytes in ${webFontsDir}, rules in ${webCssPath}`);
