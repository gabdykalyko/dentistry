import { forwardRef, useCallback } from 'react'
import { IMaskInput } from 'react-imask'
import { cn } from '@shared/lib/utils'

export interface PhoneInputProps {
  id?: string
  value: string
  onChange: (value: string) => void
  disabled?: boolean
  className?: string
  required?: boolean
  autoComplete?: string
}

export const PhoneInput = forwardRef<HTMLInputElement, PhoneInputProps>(
  ({ className, value, onChange, disabled, ...props }, ref) => {
    // Убираем автовыделение текста при фокусе, ставим курсор в начало ввода цифр
    const handleFocus = useCallback((e: React.FocusEvent<HTMLInputElement>) => {
      const input = e.target
      requestAnimationFrame(() => {
        // Позиция 4 = после "+7 (" — начало ввода цифр
        const startPos = 4
        input.setSelectionRange(startPos, startPos)
      })
    }, [])

    return (
      <IMaskInput
        mask="+{7} (000) 000-00-00"
        lazy={false}
        unmask={true}
        value={(value ?? '').startsWith('+') ? (value ?? '').slice(1) : (value ?? '')}
        onAccept={(unmasked: string) => onChange(unmasked ? `+${unmasked}` : '')}
        onFocus={handleFocus}
        placeholderChar="_"
        // The phone's digit keypad and its saved number, not a letter keyboard.
        type="tel"
        inputMode="tel"
        autoComplete="tel"
        disabled={disabled}
        inputRef={ref}
        className={cn(
          'placeholder:text-muted-foreground border-input dark:bg-input/30 h-9 w-full min-w-0 rounded-md border bg-transparent px-3 py-1 text-base shadow-2xs transition-[color,box-shadow] outline-hidden disabled:pointer-events-none disabled:cursor-not-allowed disabled:opacity-50 md:text-sm',
          'focus-visible:border-ring focus-visible:ring-ring/50 focus-visible:ring-[3px]',
          className
        )}
        {...props}
      />
    )
  }
)

PhoneInput.displayName = 'PhoneInput'
