import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import { Button } from '@shared/ui/Button'
import { TelegramLoginButton } from '@widgets/TelegramLoginButton'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@shared/ui/Dialog'
import { useCreateAppointmentRequestMutation } from '@shared/api/hooks'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'
import { track } from '@shared/lib/track'
import { pickCopy, intlLocale } from '@shared/lib/i18n/copy'

// A slot the patient clicked, read off the link the server rendered.
interface Slot {
  at: string
  dentistId: string
  dentistName: string
  clinicId: string
  clinicName: string
  price: string
}

interface BookingDialogProps {
  signedIn?: boolean
}

const COPY = {
  ru: {
    title: 'Записаться на приём',
    when: 'Когда',
    where: 'Где',
    price: 'Приём',
    confirm: 'Записаться',
    booking: 'Записываем…',
    doneTitle: 'Вы записаны',
    doneBody: 'Клиника ответит вам в Telegram.',
    signInHint: 'Чтобы записаться, войдите через Telegram: туда же придёт ответ клиники.',
    myVisits: 'Мои записи',
    close: 'Закрыть',
    failedBooking: 'Не удалось записаться на приём',
  },
  kk: {
    title: 'Қабылдауға жазылу',
    when: 'Қашан',
    where: 'Қайда',
    price: 'Қабылдау',
    confirm: 'Жазылу',
    booking: 'Жазылуда…',
    doneTitle: 'Сіз жазылдыңыз',
    doneBody: 'Клиника сізге Telegram-да жауап береді.',
    signInHint: 'Жазылу үшін Telegram арқылы кіріңіз: клиниканың жауабы да сонда келеді.',
    myVisits: 'Менің жазбаларым',
    close: 'Жабу',
    failedBooking: 'Жазылу мүмкін болмады',
  },
}

const readSlot = (link: HTMLElement): Slot | null => {
  const { slotAt, slotDentistId, slotDentistName, slotClinicId, slotClinicName, slotPrice } = link.dataset
  if (!slotAt || !slotDentistId || !slotClinicId) return null

  return {
    at: slotAt,
    dentistId: slotDentistId,
    dentistName: slotDentistName ?? '',
    clinicId: slotClinicId,
    clinicName: slotClinicName ?? '',
    price: slotPrice ?? '',
  }
}

// The whole point of this dialog is that it is the last step, not the first:
// the dentist, the clinic and the time are already decided by the click that
// opened it. All that is left is who is coming.
export const BookingDialog: React.FC<BookingDialogProps> = ({ signedIn: signedInOnLoad = false }) => {
  const copy = pickCopy(COPY)
  const [slot, setSlot] = React.useState<Slot | null>(null)
  const [signedIn, setSignedIn] = React.useState(signedInOnLoad)
  const [step, setStep] = React.useState<'details' | 'done'>('details')
  const [error, setError] = React.useState<string | null>(null)

  const [createAppointment, { isLoading: isBooking }] = useCreateAppointmentRequestMutation()

  // The slot links are plain anchors to the dentist's profile, so this page
  // works without JavaScript. Here we take the click instead and keep the
  // patient where they are.
  React.useEffect(() => {
    const onClick = (event: MouseEvent) => {
      if (event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey) return

      const link = (event.target as HTMLElement | null)?.closest<HTMLElement>('[data-slot-at]')
      if (!link) return

      const picked = readSlot(link)
      if (!picked) return

      event.preventDefault()
      track('slot_opened')
      setSlot(picked)
      setStep('details')
      setError(null)
    }

    document.addEventListener('click', onClick)
    return () => document.removeEventListener('click', onClick)
  }, [])

  const close = () => setSlot(null)

  const book = async () => {
    const result = await createAppointment({
      input: {
        dentistProfileId: slot!.dentistId,
        clinicId: slot!.clinicId,
        requestedAt: slot!.at,
      },
    }).unwrap()

    const errors = result.createAppointmentRequest?.errors ?? []
    if (errors.length) {
      setError(getMutationErrorMessages(errors))
      return
    }

    setStep('done')
  }

  const handleBook = async (event: React.FormEvent) => {
    event.preventDefault()
    setError(null)
    try {
      await book()
    } catch {
      setError(copy.failedBooking)
    }
  }

  const when = slot
    ? new Date(slot.at).toLocaleString(intlLocale(), {
        day: 'numeric',
        month: 'long',
        hour: '2-digit',
        minute: '2-digit',
      })
    : ''

  return (
    <Dialog open={slot !== null} onOpenChange={(open) => !open && close()}>
      <DialogContent className="sm:max-w-md">
        {slot && (
          <>
            <DialogHeader>
              <DialogTitle>{step === 'done' ? copy.doneTitle : copy.title}</DialogTitle>
              <DialogDescription>{slot.dentistName}</DialogDescription>
            </DialogHeader>

            <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-2 rounded-lg bg-secondary p-4 text-sm">
              <dt className="text-muted-foreground">{copy.when}</dt>
              <dd className="font-medium">{when}</dd>
              <dt className="text-muted-foreground">{copy.where}</dt>
              <dd className="font-medium">{slot.clinicName}</dd>
              {slot.price && (
                <>
                  <dt className="text-muted-foreground">{copy.price}</dt>
                  <dd className="font-medium">{Number(slot.price).toLocaleString(intlLocale())} ₸</dd>
                </>
              )}
            </dl>

            {error && <div className="rounded-md bg-danger-tint p-3 text-sm text-danger">{error}</div>}

            {step === 'done' && (
              <div className="space-y-4">
                <p className="text-sm text-muted-foreground">{copy.doneBody}</p>
                <div className="flex gap-3">
                  <a
                    href="/visits"
                    className="flex-1 rounded-md bg-primary px-4 py-2.5 text-center text-sm font-medium text-primary-foreground"
                  >
                    {copy.myVisits}
                  </a>
                  <Button type="button" variant="ghost" onClick={close}>
                    {copy.close}
                  </Button>
                </div>
              </div>
            )}

            {step === 'details' && !signedIn && (
              <div className="space-y-3">
                <p className="text-sm text-muted-foreground">{copy.signInHint}</p>
                <TelegramLoginButton onSignedIn={() => setSignedIn(true)} />
                <LegalNote />
              </div>
            )}
            {step === 'details' && signedIn && (
              <form onSubmit={handleBook} className="space-y-4">
                <Button type="submit" className="w-full" disabled={isBooking}>
                  {isBooking ? copy.booking : copy.confirm}
                </Button>
                <LegalNote />
              </form>
            )}
          </>
        )}
      </DialogContent>
    </Dialog>
  )
}
