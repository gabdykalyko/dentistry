import { Stack, router } from 'expo-router'
import { Text } from 'react-native'

import { FormScroll } from '@/components/FormScroll'
import { useGraphQLMutation } from '@/api/query'
import { CREATE_CLINIC } from '@/api/documents'
import type { CreateClinicMutation, CreateClinicMutationVariables } from '@/api/generated/types'
import { ClinicForm } from '@/components/cabinet/ClinicForm'
import { formStyles } from '@/components/cabinet/Form'
import { SignInFirst } from '@/components/SignInFirst'
import { CABINET_STALE } from '@/lib/cabinet'
import { useSession } from '@/lib/session'

// Registering a clinic: whoever does it becomes its admin, and the clinic
// waits for moderation before it shows in the catalogue.
export default function NewClinicScreen() {
  const { signedIn, copy } = useSession()
  const text = copy.cabinet
  const create = useGraphQLMutation<CreateClinicMutation, CreateClinicMutationVariables>(CREATE_CLINIC, CABINET_STALE)

  if (!signedIn) return <SignInFirst />

  return (
    <FormScroll contentContainerStyle={formStyles.screen}>
      <Stack.Screen options={{ title: text.clinic.newTitle }} />
      <Text style={formStyles.lead}>{text.clinic.newLead}</Text>
      <ClinicForm
        initial={{ name: '', city: text.clinic.defaultCity, address: '', phone: '', email: '', whatsapp: '', description: '' }}
        submitLabel={text.clinic.create}
        submit={async (card) => {
          const data = await create
            .mutateAsync({ input: { ...card, whatsapp: card.whatsapp || undefined, description: card.description || undefined } })
            .catch(() => null)
          const result = data?.createClinic
          if (!result) return null
          if (result.clinic) router.replace({ pathname: '/clinics/[id]', params: { id: result.clinic.id } })
          return result.errors
        }}
      />
    </FormScroll>
  )
}
