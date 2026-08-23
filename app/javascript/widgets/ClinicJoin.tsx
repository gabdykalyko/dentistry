import React from 'react'
import { useRequestClinicMembershipMutation } from '@shared/api/hooks'
import { Button } from '@shared/ui/Button'
import { getMutationErrorMessages } from '@shared/lib/i18n/errors'

// Shown on a clinic profile only to a visitor who has a dentist profile, so the
// server decides whether the placeholder exists at all.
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
      setError('Не удалось отправить запрос в клинику.')
    }
  }

  if (sent) {
    return <p className="text-sm text-emerald-700">Запрос отправлен. Ответ появится в кабинете.</p>
  }

  return (
    <div className="flex flex-wrap items-center gap-3">
      <Button onClick={handleRequest} disabled={isLoading}>
        {isLoading ? 'Отправка...' : 'Запросить работу в клинике'}
      </Button>
      {error ? <p className="text-sm text-red-700">{error}</p> : null}
    </div>
  )
}
