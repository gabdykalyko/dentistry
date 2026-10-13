// The site's design tokens (app/javascript/app/index.css), so the app and the
// web read as one product: warm paper, warm greys, one pine accent, borders
// rather than shadows. Change a colour there and here together.
export const colors = {
  canvas: '#fffdfb',
  surface: '#ffffff',
  sand: '#f6f1ea',
  line: '#e7e1d8',
  lineStrong: '#d6cec1',
  ink: '#1c1b19',
  inkSoft: '#5a554d',
  inkFaint: '#8a8378',
  pine: '#1f6f5c',
  pineStrong: '#17594a',
  pineTint: '#e9f2ef',
  warn: '#8a5a12',
  warnTint: '#fdf4e5',
  danger: '#b3261e',
  dangerTint: '#fdeceb',
} as const

export const radius = { sm: 6, md: 10, lg: 14 } as const
export const space = (n: number) => n * 4
