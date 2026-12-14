// The design tokens, shared with the site: design/tokens.json is the one
// source, scripts/build-tokens.mjs writes ./tokens.ts from it. Warm paper,
// warm greys, one pine accent, borders rather than shadows. Change a colour in
// tokens.json, never here or in a screen.
export { colors, fonts, type ColorName } from './tokens'
import { radius as tokenRadius } from './tokens'

export const radius = { sm: tokenRadius.sm, md: tokenRadius.md, lg: tokenRadius.lg } as const
export const space = (n: number) => n * 4
