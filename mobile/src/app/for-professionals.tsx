import { Stack, router } from 'expo-router'
import { ScrollView, Text } from 'react-native'

import { Button, formStyles } from '@/components/cabinet/Form'
import { SignInFirst } from '@/components/SignInFirst'
import { useSession } from '@/lib/session'

// «Врачам и клиникам»: the two ways in, as on the site's /for-clinics page.
// Reached from the small link at the bottom of the profile, so a patient's
// profile is not about professional accounts.
export default function ForProfessionalsScreen() {
  const { signedIn, copy, user } = useSession()
  const text = copy.cabinet

  if (!signedIn) return <SignInFirst />

  const hasProfile = Boolean(user?.dentistProfile)
  const hasClinics = Boolean(user?.managedClinics.length)

  return (
    <ScrollView contentContainerStyle={formStyles.screen}>
      <Stack.Screen options={{ title: text.forProfessionals }} />
      <Text style={formStyles.lead}>{text.forProfessionalsLead}</Text>
      <Button
        label={hasProfile ? text.doctorProfile : text.createDoctorProfile}
        onPress={() => router.push('/doctor')}
        testID="for-professionals-doctor"
      />
      <Button
        label={hasClinics ? text.myClinics : text.registerClinic}
        kind="secondary"
        onPress={() => router.push(hasClinics ? '/clinics' : '/clinics/new')}
        testID="for-professionals-clinic"
      />
    </ScrollView>
  )
}
