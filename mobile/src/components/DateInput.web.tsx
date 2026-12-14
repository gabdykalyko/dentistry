import { createElement } from 'react'

import { colors, radius } from '@/lib/theme'

// The web build's date field: the browser's own <input type="date">, which
// already speaks the page's language and works on a phone and a desktop.
const isoDate = (date: Date) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`

const parse = (value: string) => {
  const [year, month, day] = value.split('-').map(Number)
  return year && month && day ? new Date(year, month - 1, day) : undefined
}

const style = {
  font: 'inherit',
  fontSize: 15,
  color: colors.ink,
  background: colors.surface,
  border: `1px solid ${colors.lineStrong}`,
  borderRadius: radius.md,
  padding: '8px 12px',
  minHeight: 44,
  boxSizing: 'border-box',
}

export function DateInput({
  value,
  onChange,
  minimum,
  maximum,
}: {
  value: Date
  onChange: (date: Date) => void
  minimum?: Date
  maximum?: Date
  locale: string
}) {
  return createElement('input', {
    type: 'date',
    value: isoDate(value),
    min: minimum ? isoDate(minimum) : undefined,
    max: maximum ? isoDate(maximum) : undefined,
    onChange: (event: { target: { value: string } }) => {
      const date = parse(event.target.value)
      if (date) onChange(date)
    },
    style,
  })
}

export function DatePrompt({
  minimum,
  maximum,
  onPick,
}: {
  minimum: Date
  maximum: Date
  locale: string
  onPick: (date?: Date) => void
}) {
  return createElement('input', {
    type: 'date',
    autoFocus: true,
    min: isoDate(minimum),
    max: isoDate(maximum),
    onChange: (event: { target: { value: string } }) => onPick(parse(event.target.value)),
    onBlur: (event: { target: { value: string } }) => !event.target.value && onPick(undefined),
    style,
  })
}
