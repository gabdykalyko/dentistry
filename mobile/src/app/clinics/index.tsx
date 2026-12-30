import { Link, Stack, router } from 'expo-router'
import { Pressable, ScrollView, Text, View } from 'react-native'

import { Badge, Button, formStyles, moderationTone } from '@/components/cabinet/Form'
import { usePullToRefresh } from '@/components/pull-to-refresh'
import { SignInFirst } from '@/components/SignInFirst'
import { useCabinet } from '@/lib/cabinet'
import { useSession } from '@/lib/session'

// The clinics this person runs, each with where moderation stands, and the
// way to register another.
export default function ClinicsScreen() {
  const { signedIn, copy } = useSession()
  const text = copy.cabinet
  const { clinics, memberships, isPending, refetch } = useCabinet()
  const refreshControl = usePullToRefresh(refetch)

  if (!signedIn) return <SignInFirst />

  return (
    <ScrollView contentContainerStyle={formStyles.screen} refreshControl={refreshControl}>
      <Stack.Screen options={{ title: text.myClinics }} />
      {isPending ? null : clinics.length ? (
        clinics.map((clinic) => {
          const waiting = memberships.filter((item) => item.clinic.id === clinic.id && item.status === 'pending_clinic').length
          return (
            <Link key={clinic.id} href={{ pathname: '/clinics/[id]', params: { id: clinic.id } }} asChild>
              <Pressable style={formStyles.card} accessibilityRole="button" testID="clinic-card">
                <View style={formStyles.row}>
                  <Badge label={text.moderation[clinic.status] ?? clinic.status} tone={moderationTone(clinic.status)} />
                  {waiting ? <Badge label={`${text.clinic.status.pending_clinic}: ${waiting}`} tone="wait" /> : null}
                </View>
                <Text style={formStyles.title}>{clinic.name}</Text>
                <Text style={formStyles.muted}>{[clinic.city, clinic.address].filter(Boolean).join(', ')}</Text>
              </Pressable>
            </Link>
          )
        })
      ) : (
        <Text style={formStyles.lead}>{text.clinic.none}</Text>
      )}
      <Button label={text.registerClinic} kind={clinics.length ? 'secondary' : 'primary'} onPress={() => router.push('/clinics/new')} testID="clinic-register" />
    </ScrollView>
  )
}
