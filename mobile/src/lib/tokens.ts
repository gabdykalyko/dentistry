// Generated from design/tokens.json by scripts/build-tokens.mjs — do not edit.
export const colors = {
  "canvas": "#fbf7f1",
  "surface": "#ffffff",
  "sand": "#f1e9dd",
  "line": "#e5dccd",
  "lineStrong": "#d3c7b4",
  "ink": "#1d1b17",
  "inkSoft": "#5d574c",
  "inkFaint": "#736a5d",
  "pine": "#1f6f5c",
  "pineStrong": "#17594a",
  "pineTint": "#e3efe9",
  "onPine": "#ffffff",
  "gold": "#9a7022",
  "goldTint": "#f7eedb",
  "clay": "#c8754a",
  "warn": "#8a5a12",
  "warnTint": "#fdf4e5",
  "danger": "#b3261e",
  "dangerTint": "#fdeceb"
} as const

export type ColorName = keyof typeof colors

export const fonts = {
  "display": "Lora",
  "text": "Manrope"
} as const

export const radius = {
  "sm": 6,
  "md": 10,
  "control": 12,
  "lg": 14
} as const
