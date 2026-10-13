import React from 'react'
import { pickCopy } from '@shared/lib/i18n/copy'
import { useInviteDentistToClinicMutation } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'

interface DentistInviteProps {
  dentistProfileId: string
  clinics: Array<{ id: string; name: string }>
}

// Shown on a dentist profile only to someone who administers a clinic, so the
// server decides whether to render the placeholder at all.
const COPY = pickCopy({
  ru: { failed: 'Не удалось пригласить врача в клинику.', sending: 'Отправка…', submit: 'Пригласить в клинику', sent: 'Приглашение отправлено. Ответ появится в кабинете.', from: 'Пригласить от' },
  kk: { failed: 'Дәрігерді клиникаға шақыру мүмкін болмады.', sending: 'Жіберілуде…', submit: 'Клиникаға шақыру', sent: 'Шақыру жіберілді. Жауап кабинетте көрінеді.', from: 'Шақыру:' },
})

export const DentistInvite: React.FC<DentistInviteProps> = ({ dentistProfileId, clinics }) => {
  const [clinicId, setClinicId] = React.useState(clinics[0]?.id ?? '')
  const [error, setError] = React.useState<string | null>(null)
  const [sent, setSent] = React.useState(false)
  const [invite, { isLoading }] = useInviteDentistToClinicMutation()

  const handleInvite = async () => {
    setError(null)

    try {
      const result = await invite({ input: { clinicId, dentistProfileId } }).unwrap()
      const errors = result.inviteDentistToClinic?.errors ?? []

      if (errors.length) {
        setError(getMutationErrorMessages(errors))
        return
      }

      setSent(true)
    } catch {
      setError(COPY.failed)
    }
  }

  if (sent) {
    return <p className="text-sm text-pine-strong">{COPY.sent}</p>
  }

  return (
    <div className="flex flex-wrap items-center gap-3">
      <select
        value={clinicId}
        onChange={(event) => setClinicId(event.target.value)}
        className="rounded-md border border-line-strong bg-white px-3 py-2 text-sm"
      >
        {clinics.map((clinic) => (
          <option key={clinic.id} value={clinic.id}>
            {COPY.from} {clinic.name}
          </option>
        ))}
      </select>
      <Button onClick={handleInvite} disabled={isLoading || !clinicId}>
        {isLoading ? COPY.sending : COPY.submit}
      </Button>
      {error ? <p className="text-sm text-danger">{error}</p> : null}
    </div>
  )
}
