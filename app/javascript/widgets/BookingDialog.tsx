import React from 'react'
import { LegalNote } from '@shared/ui/LegalNote'
import { Button } from '@shared/ui/Button'
import { TelegramLoginButton } from '@widgets/TelegramLoginButton'
import { BookingDone, WhatsappLink } from '@widgets/BookingDone'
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
import { formatInAlmaty } from '@shared/lib/datetime'

// A slot the patient clicked, read off the link the server rendered.
interface Slot {
  at: string
  dentistId: string
  dentistName: string
  clinicId: string
  clinicName: string
  price: string
  // The bare number (dentist's own, else the clinic's), when there is one.
  whatsapp: string
  // The procedure whose page the time was on, when it was one.
  serviceId?: string
  serviceTitle?: string
}

interface BookingDialogProps {
  signedIn?: boolean
}

const COPY = {
  ru: {
    title: 'Записаться на приём',
    when: 'Когда',
    where: 'Где',
    service: 'Процедура',
    price: 'Приём',
    confirm: 'Записаться',
    booking: 'Записываем…',
    doneTitle: 'Заявка отправлена',
    signInHint: 'Чтобы записаться, войдите через Telegram: туда же придёт ответ клиники.',
    close: 'Закрыть',
    failedBooking: 'Не удалось записаться на приём',
    pickAnother: 'Выбрать другое время',
    orWrite: 'Или напишите в клинику в WhatsApp',
    // Must read like whatsapp.message.dentist_at in config/locales.
    whatsappMessage: (dentist: string, clinic: string) =>
      `Здравствуйте! Пишу с сайта StomDoc: хочу записаться к врачу ${dentist} в клинике «${clinic}».`,
  },
  kk: {
    title: 'Қабылдауға жазылу',
    when: 'Қашан',
    where: 'Қайда',
    service: 'Ем-шара',
    price: 'Қабылдау',
    confirm: 'Жазылу',
    booking: 'Жазылуда…',
    doneTitle: 'Өтінім жіберілді',
    signInHint: 'Жазылу үшін Telegram арқылы кіріңіз: клиниканың жауабы да сонда келеді.',
    close: 'Жабу',
    failedBooking: 'Жазылу мүмкін болмады',
    pickAnother: 'Басқа уақыт таңдау',
    orWrite: 'Немесе клиникаға WhatsApp-та жазыңыз',
    whatsappMessage: (dentist: string, clinic: string) =>
      `Сәлеметсіз бе! StomDoc сайтынан жазып отырмын: «${clinic}» клиникасында ${dentist} дәрігерге қабылдауға жазылғым келеді.`,
  },
}

const readSlot = (link: HTMLElement): Slot | null => {
  const { slotAt, slotDentistId, slotDentistName, slotClinicId, slotClinicName, slotPrice, slotWhatsapp, slotServiceId, slotServiceTitle } = link.dataset
  if (!slotAt || !slotDentistId || !slotClinicId) return null

  return {
    at: slotAt,
    dentistId: slotDentistId,
    dentistName: slotDentistName ?? '',
    clinicId: slotClinicId,
    clinicName: slotClinicName ?? '',
    price: slotPrice ?? '',
    whatsapp: slotWhatsapp ?? '',
    serviceId: slotServiceId,
    serviceTitle: slotServiceTitle,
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
  // Somebody else took this time: there is nothing to confirm here any more.
  const [taken, setTaken] = React.useState(false)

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
      setTaken(false)
    }

    document.addEventListener('click', onClick)
    return () => document.removeEventListener('click', onClick)
  }, [])

  const close = () => setSlot(null)

  const whatsappUrl = slot?.whatsapp
    ? `https://wa.me/${slot.whatsapp.replace(/\D/g, '')}?text=${encodeURIComponent(
        copy.whatsappMessage(slot.dentistName, slot.clinicName)
      )}`
    : undefined

  const book = async () => {
    const result = await createAppointment({
      input: {
        dentistProfileId: slot!.dentistId,
        clinicId: slot!.clinicId,
        requestedAt: slot!.at,
        serviceId: slot!.serviceId,
      },
    }).unwrap()

    const errors = result.createAppointmentRequest?.errors ?? []
    if (errors.length) {
      setError(getMutationErrorMessages(errors))
      setTaken(errors.some((failure) => failure.code === 'SLOT_UNAVAILABLE'))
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
    ? formatInAlmaty(slot.at, intlLocale(), {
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
              <DialogTitle className={step === 'done' ? 'sr-only' : undefined}>
                {step === 'done' ? copy.doneTitle : copy.title}
              </DialogTitle>
              <DialogDescription className={step === 'done' ? 'sr-only' : undefined}>{slot.dentistName}</DialogDescription>
            </DialogHeader>

            {step === 'details' && (
              <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-2 rounded-lg bg-secondary p-4 text-sm">
                <dt className="text-muted-foreground">{copy.when}</dt>
                <dd className="font-medium">{when}</dd>
                <dt className="text-muted-foreground">{copy.where}</dt>
                <dd className="font-medium">{slot.clinicName}</dd>
                {slot.serviceTitle && (
                  <>
                    <dt className="text-muted-foreground">{copy.service}</dt>
                    <dd className="font-medium">{slot.serviceTitle}</dd>
                  </>
                )}
                {slot.price && (
                  <>
                    <dt className="text-muted-foreground">{copy.price}</dt>
                    <dd className="font-medium">{Number(slot.price).toLocaleString('ru-RU')} ₸</dd>
                  </>
                )}
              </dl>
            )}

            {error && <div className="rounded-md bg-danger-tint p-3 text-sm text-danger">{error}</div>}

            {step === 'done' && (
              <BookingDone
                dentistName={slot.dentistName}
                clinicName={slot.clinicName}
                at={slot.at}
                whatsappUrl={whatsappUrl}
                onAgain={close}
                againLabel={copy.close}
              />
            )}

            {step === 'details' && !signedIn && (
              <div className="space-y-3">
                <p className="text-sm text-muted-foreground">{copy.signInHint}</p>
                <TelegramLoginButton onSignedIn={() => setSignedIn(true)} />
                <LegalNote />
              </div>
            )}
            {taken && (
              <Button type="button" className="w-full" onClick={() => window.location.reload()}>
                {copy.pickAnother}
              </Button>
            )}
            {step === 'details' && signedIn && !taken && (
              <form onSubmit={handleBook} className="space-y-4">
                <Button type="submit" className="w-full" disabled={isBooking}>
                  {isBooking ? copy.booking : copy.confirm}
                </Button>
                <LegalNote />
              </form>
            )}
            {step === 'details' && whatsappUrl && (
              <div className="border-t border-line pt-4 text-center">
                <WhatsappLink url={whatsappUrl} label={copy.orWrite} className="inline-flex items-center gap-2 text-sm font-semibold text-pine transition hover:text-pine-strong" />
              </div>
            )}
          </>
        )}
      </DialogContent>
    </Dialog>
  )
}
