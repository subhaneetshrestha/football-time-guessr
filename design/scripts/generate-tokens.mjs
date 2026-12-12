#!/usr/bin/env node
// Generates the per-app token files from design/tokens.json.
// Usage: node design/scripts/generate-tokens.mjs [--check]
// --check regenerates in memory and exits 1 naming every output that is stale.

import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, resolve, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, '../..');
const tokens = JSON.parse(readFileSync(resolve(here, '../tokens.json'), 'utf8'));

const SOURCE = 'design/tokens.json';
const SCRIPT = 'design/scripts/generate-tokens.mjs';
const THEMES = ['light', 'dark'];

const pick = (value, theme) => (typeof value === 'string' ? value : value[theme]);
const commaSpace = (css) => css.replace(/,\s*/g, ', ');
const singleQuoted = (css) => css.replace(/"/g, "'");

const colors = tokens.color.tokens;
const shadows = tokens.shadow.tokens;
const radii = tokens.radius.tokens;
const spacing = tokens.spacing.tokens;
const families = tokens.type.families;
const styles = tokens.type.groups.flatMap((group) => group.styles);

/** Raw custom properties for one theme: colours and shadows. */
const themeVars = (theme) => [
  ...colors.map((c) => `--${c.name}: ${pick(c.value, theme)};`),
  ...shadows.map((s) => `--${s.name}: ${commaSpace(pick(s.value, theme))};`),
];

const block = (selector, lines) => `${selector} {\n${lines.map((l) => `  ${l}`).join('\n')}\n}\n`;

const familyVar = (name) => `--font-${name}: ${singleQuoted(families[name])};`;

const staticVars = () => [
  ...spacing.map((s) => `--${s.name}: ${s.value};`),
  ...radii.map((r) => `--${r.name}: ${r.value};`),
  ...Object.keys(families).map(familyVar),
];

const webCss = () => {
  const light = ['color-scheme: light;', ...themeVars('light')];
  const dark = ['color-scheme: dark;', ...themeVars('dark')];
  const prefersDark = block(':root:not([data-theme])', dark)
    .split('\n')
    .map((l) => (l ? `  ${l}` : l))
    .join('\n');
  const theme = [
    ...colors.map((c) => `--color-${c.name}: var(--${c.name});`),
    ...Object.keys(families).map(familyVar),
    ...radii.map((r) => `--${r.name}: ${r.value};`),
    ...styles.flatMap((s) => [
      `--text-${s.name}: ${s.fontSize};`,
      `--text-${s.name}--line-height: ${s.lineHeight};`,
      `--text-${s.name}--font-weight: ${s.fontWeight};`,
    ]),
  ];
  const spacingTable = spacing.map(
    (s, i) => `   ${s.name}  ${s.value.padEnd(4)} p-${[1, 2, 3, 4, 6, 8, 12, 16][i]}`,
  );
  return [
    `/* Generated from ${SOURCE} by ${SCRIPT}. Do not edit. */\n`,
    block(":root,\n[data-theme='light']", light),
    block("[data-theme='dark']", dark),
    `@media (prefers-color-scheme: dark) {\n${prefersDark}}\n`,
    block(':root', staticVars()),
    `/* Spacing: the design scale is already on Tailwind's 4px grid, so use the\n   built-in steps and do not remap them (design space-5 is 24px, Tailwind p-5 is 20px).\n${spacingTable.join('\n')}\n*/\n`,
    block('@theme inline', theme),
    ...shadows.map((s) => block(`@utility ${s.name}`, [`box-shadow: var(--${s.name});`])),
  ].join('\n');
};


const camel = (name) => name.replace(/-(\w)/g, (_, c) => c.toUpperCase());

const px = (value) => Number.parseFloat(value);
const dartColor = (hex) => `Color(0xFF${hex.slice(1).toUpperCase()})`;
const DART_IMPORT = "import 'package:material_ui/material_ui.dart';";
const dartHeader = `// Generated from ${SOURCE} by ${SCRIPT}. Do not edit.\n`;

const colorFields = colors.map((c) => camel(c.name));

const dartColorsInstance = (theme) =>
  colors.map((c) => `    ${camel(c.name)}: ${dartColor(c.value[theme])},`).join('\n');

const dartColorsFile = () => {
  const each = (fn) => colorFields.map(fn).join('\n');
  return `${dartHeader}
${DART_IMPORT}

/// Design colours as a theme extension. Read with
/// \`Theme.of(context).extension<AppColors>()!\`.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
${each((f) => `    required this.${f},`)}
  });

${each((f) => `  final Color ${f};`)}

  static const light = AppColors(
${dartColorsInstance('light')}
  );

  static const dark = AppColors(
${dartColorsInstance('dark')}
  );

  @override
  AppColors copyWith({
${each((f) => `    Color? ${f},`)}
  }) {
    return AppColors(
${each((f) => `      ${f}: ${f} ?? this.${f},`)}
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
${each((f) => `      ${f}: Color.lerp(${f}, other.${f}, t)!,`)}
    );
  }
}
`;
};

const familyConst = (name) => `  static const ${name} = '${families[name].split(',')[0].replace(/"/g, '')}';`;

const dartTokensFile = () => {
  const textStyles = tokens.type.groups.flatMap((group) =>
    group.styles.map(
      (s) => `  static const ${camel(s.name)} = TextStyle(
    fontFamily: AppFonts.${group.family},
    fontSize: ${px(s.fontSize)},
    height: ${px(s.lineHeight)} / ${px(s.fontSize)},
    fontWeight: FontWeight.w${s.fontWeight},
  );`,
    ),
  );
  return `${dartHeader}
${DART_IMPORT}

/// Font family names, declared in pubspec.yaml and bundled by design/scripts/fetch-fonts.mjs.
abstract final class AppFonts {
${Object.keys(families).map(familyConst).join('\n')}
}

abstract final class AppSpacing {
${spacing.map((s) => `  static const double ${camel(s.name)} = ${px(s.value)};`).join('\n')}
}

abstract final class AppRadius {
${radii.map((r) => `  static const double ${camel(r.name.replace('radius-', ''))} = ${px(r.value)};`).join('\n')}
}

abstract final class AppTextStyles {
${textStyles.join('\n\n')}
}
`;
};

/** Every generated file: output path (from the repo root) and its renderer. */
const outputs = [
  { path: 'apps/web/src/design-tokens.css', render: webCss },
  { path: 'apps/mobile/lib/core/theme/app_colors.dart', render: dartColorsFile },
  { path: 'apps/mobile/lib/core/theme/app_tokens.dart', render: dartTokensFile },
];

const check = process.argv.includes('--check');
const stale = [];
for (const { path, render } of outputs) {
  const file = resolve(repoRoot, path);
  const next = render();
  if (check) {
    let current = null;
    try {
      current = readFileSync(file, 'utf8');
    } catch {}
    if (current !== next) stale.push(path);
  } else {
    mkdirSync(dirname(file), { recursive: true });
    writeFileSync(file, next);
    console.log(`wrote ${relative(repoRoot, file)}`);
  }
}
if (stale.length) {
  console.error(`Stale generated files (run node ${SCRIPT}):\n${stale.map((p) => `  ${p}`).join('\n')}`);
  process.exit(1);
}
