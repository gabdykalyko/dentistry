#!/usr/bin/env node
// design/tokens.json is the one source of StomDoc's colours, type, shadows and
// radii. This writes it out for each client:
//   app/javascript/app/tokens.css  Tailwind @theme for the site and its islands
//   mobile/src/lib/tokens.ts       a typed object for the Expo app's StyleSheets
// Both outputs are committed (the Rails image does not copy mobile/, and a
// reader should see the values without running anything); CI runs `--check`
// and fails when one is out of date.
//
//   node scripts/build-tokens.mjs [--check]
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const tokens = JSON.parse(fs.readFileSync(path.join(root, 'design/tokens.json'), 'utf8'))
const check = process.argv.includes('--check')

const kebab = (s) => s.replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase()
const banner = 'Generated from design/tokens.json by scripts/build-tokens.mjs — do not edit.'

const fail = (message) => {
  console.error(`design/tokens.json: ${message}`)
  process.exit(1)
}

for (const [name, value] of Object.entries(tokens.color)) {
  if (!/^#[0-9a-f]{6}$/.test(value)) fail(`color.${name} must be #rrggbb in lower case, got ${value}`)
}
for (const [name, ref] of Object.entries(tokens.shadcn)) {
  if (!(ref in tokens.color)) fail(`shadcn.${name} points at "${ref}", which is not a colour`)
}

// "h s% l%", the form the shadcn variables are read in: hsl(var(--primary)).
const hsl = (hex) => {
  const [r, g, b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255)
  const max = Math.max(r, g, b)
  const min = Math.min(r, g, b)
  const l = (max + min) / 2
  let h = 0
  let s = 0
  if (max !== min) {
    const d = max - min
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
    if (max === r) h = (g - b) / d + (g < b ? 6 : 0)
    else if (max === g) h = (b - r) / d + 2
    else h = (r - g) / d + 4
    h *= 60
  }
  return `${Math.round(h)} ${Math.round(s * 100)}% ${Math.round(l * 100)}%`
}

const lines = (entries, format) => entries.map(([k, v]) => format(k, v)).join('\n')

const css = `/* ${banner} */

@theme {
  --font-sans: '${tokens.font.text}', ui-sans-serif, system-ui, sans-serif;
  --font-display: '${tokens.font.display}', ui-serif, Georgia, serif;

${lines(Object.entries(tokens.color), (k, v) => `  --color-${kebab(k)}: ${v};`)}

${lines(Object.entries(tokens.shadow), (k, v) => `  --shadow-${kebab(k)}: ${v};`)}
}

@layer base {
  :root {
${lines(Object.entries(tokens.shadcn), (k, ref) => `    --${kebab(k)}: ${hsl(tokens.color[ref])};`)}
    --radius: ${tokens.radius.control / 16}rem;
  }
}
`

const ts = `// ${banner}
export const colors = ${JSON.stringify(tokens.color, null, 2)} as const

export type ColorName = keyof typeof colors

export const fonts = ${JSON.stringify(tokens.font, null, 2)} as const

export const radius = ${JSON.stringify(tokens.radius, null, 2)} as const
`

const outputs = [
  ['app/javascript/app/tokens.css', css],
  ['mobile/src/lib/tokens.ts', ts],
]

let stale = 0
for (const [rel, body] of outputs) {
  const file = path.join(root, rel)
  const current = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null
  if (current === body) continue
  if (check) {
    console.error(`${rel} is out of date: run node scripts/build-tokens.mjs`)
    stale++
  } else {
    fs.writeFileSync(file, body)
    console.log(`wrote ${rel}`)
  }
}
process.exit(stale ? 1 : 0)
