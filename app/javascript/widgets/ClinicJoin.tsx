import React from 'react'
import { pickCopy } from '@shared/lib/i18n/copy'
import { useRequestClinicMembershipMutation } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'

// Shown on a clinic profile only to a visitor who has a dentist profile, so the
// server decides whether the placeholder exists at all.
const COPY = pickCopy({
  ru: { failed: 'Не удалось отправить запрос в клинику.', sending: 'Отправка…', submit: 'Запросить работу в клинике', sent: 'Запрос отправлен. Ответ появится в кабинете.' },
  kk: { failed: 'Клиникаға сұраныс жіберу мүмкін болмады.', sending: 'Жіберілуде…', submit: 'Клиникада жұмыс сұрау', sent: 'Сұраныс жіберілді. Жауап кабинетте көрінеді.' },
})

export const ClinicJoin: React.FC<{ clinicId: string }> = ({ clinicId }) => {
  const [error, setError] = React.useState<string | null>(null)
  const [sent, setSent] = React.useState(false)
  const [requestMembership, { isLoading }] = useRequestClinicMembershipMutation()

  const handleRequest = async () => {
    setError(null)

    try {
      const result = await requestMembership({ input: { clinicId } }).unwrap()
      const errors = result.requestClinicMembership?.errors ?? []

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
    return <p className="text-sm text-emerald-700">{COPY.sent}</p>
  }

  return (
    <div className="flex flex-wrap items-center gap-3">
      <Button onClick={handleRequest} disabled={isLoading}>
        {isLoading ? COPY.sending : COPY.submit}
      </Button>
      {error ? <p className="text-sm text-red-700">{error}</p> : null}
    </div>
  )
}
