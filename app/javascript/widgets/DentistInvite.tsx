import React from 'react'
import { useInviteDentistToClinicMutation } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'

interface DentistInviteProps {
  dentistProfileId: string
  clinics: Array<{ id: string; name: string }>
}

// Shown on a dentist profile only to someone who administers a clinic, so the
// server decides whether to render the placeholder at all.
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
      setError('Не удалось пригласить врача в клинику.')
    }
  }

  if (sent) {
    return <p className="text-sm text-emerald-700">Приглашение отправлено. Ответ появится в кабинете.</p>
  }

  return (
    <div className="flex flex-wrap items-center gap-3">
      <select
        value={clinicId}
        onChange={(event) => setClinicId(event.target.value)}
        className="rounded-md border border-gray-300 bg-white px-3 py-2 text-sm"
      >
        {clinics.map((clinic) => (
          <option key={clinic.id} value={clinic.id}>
            Пригласить от {clinic.name}
          </option>
        ))}
      </select>
      <Button onClick={handleInvite} disabled={isLoading || !clinicId}>
        {isLoading ? 'Отправка...' : 'Пригласить в клинику'}
      </Button>
      {error ? <p className="text-sm text-red-700">{error}</p> : null}
    </div>
  )
}
