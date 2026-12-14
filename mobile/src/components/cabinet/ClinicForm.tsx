import { useState } from 'react'
import { Text } from 'react-native'

import { Button, Field, formStyles } from '@/components/cabinet/Form'
import { describeErrors } from '@/lib/cabinet'
import { useSession } from '@/lib/session'

export type ClinicCard = {
  name: string
  city: string
  address: string
  phone: string
  email: string
  whatsapp: string
  description: string
}

type Errors = ReadonlyArray<{ code: string; field?: string | null }>

// A clinic's card, for registering one and for changing it: the same fields
// the server requires (name, city, address, phone, email), WhatsApp and a
// description. `submit` answers with the mutation's errors, or null when it
// could not reach the server.
export function ClinicForm({
  initial,
  submitLabel,
  submit,
}: {
  initial: ClinicCard
  submitLabel: string
  submit: (card: ClinicCard) => Promise<Errors | null>
}) {
  const { copy } = useSession()
  const text = copy.cabinet
  const [card, setCard] = useState(initial)
  const [error, setError] = useState<string | null>(null)
  const [saved, setSaved] = useState(false)
  const [busy, setBusy] = useState(false)
  const set = (field: keyof ClinicCard) => (value: string) => {
    setSaved(false)
    setCard((current) => ({ ...current, [field]: value }))
  }

  const save = async () => {
    setBusy(true)
    setError(null)
    setSaved(false)
    const errors = await submit({
      ...card,
      name: card.name.trim(),
      city: card.city.trim(),
      address: card.address.trim(),
      phone: card.phone.trim(),
      email: card.email.trim(),
      whatsapp: card.whatsapp.trim(),
      description: card.description.trim(),
    })
    setBusy(false)
    if (!errors) return setError(text.failed)
    const problem = describeErrors(errors, copy)
    if (problem) return setError(problem)
    setSaved(true)
  }

  return (
    <>
      <Field label={text.fields.name} value={card.name} onChangeText={set('name')} testID="clinic-name" />
      <Field label={text.fields.city} value={card.city} onChangeText={set('city')} testID="clinic-city" />
      <Field label={text.fields.address} value={card.address} onChangeText={set('address')} testID="clinic-address" />
      <Field label={text.fields.phone} value={card.phone} onChangeText={set('phone')} keyboardType="phone-pad" testID="clinic-phone" />
      <Field
        label={text.fields.email}
        value={card.email}
        onChangeText={set('email')}
        keyboardType="email-address"
        autoCapitalize="none"
        autoCorrect={false}
        testID="clinic-email"
      />
      <Field
        label={text.fields.whatsapp}
        value={card.whatsapp}
        onChangeText={set('whatsapp')}
        keyboardType="phone-pad"
        placeholder="+7 701 123 45 67"
        hint={text.clinic.whatsappHint}
        testID="clinic-whatsapp"
      />
      <Field label={text.fields.description} value={card.description} onChangeText={set('description')} multiline testID="clinic-description" />
      {error ? <Text style={formStyles.error}>{error}</Text> : null}
      {saved ? <Text style={formStyles.saved}>✓ {text.saved}</Text> : null}
      <Button label={submitLabel} onPress={save} busy={busy} testID="clinic-save" />
    </>
  )
}
