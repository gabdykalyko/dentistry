import { Stack, router } from 'expo-router'
import { useEffect, useState } from 'react'
import { Text, View } from 'react-native'

import { FormScroll } from '@/components/FormScroll'
import { keys, useGraphQL, useGraphQLMutation } from '@/api/query'
import { RESPOND_MEMBERSHIP, SPECIALIZATIONS, UPSERT_DENTIST_PROFILE } from '@/api/documents'
import type {
  RespondMembershipMutation,
  RespondMembershipMutationVariables,
  SpecializationsQuery,
  UpsertDentistProfileMutation,
  UpsertDentistProfileMutationVariables,
} from '@/api/generated/types'
import { Badge, Button, Chip, Field, Section, formStyles, moderationTone } from '@/components/cabinet/Form'
import { SignInFirst } from '@/components/SignInFirst'
import { CABINET_STALE, describeErrors, useCabinet } from '@/lib/cabinet'
import { useSession } from '@/lib/session'
import { openSitePage } from '@/lib/site'

// The doctor's own profile: create it, or change what patients read (years,
// about, specialisations), see where moderation stands, and answer the
// clinics that invite them. The portrait, education and cases are still the
// site's pages.
export default function DoctorScreen() {
  const { signedIn, copy, locale, user } = useSession()
  const text = copy.cabinet
  const cabinet = useCabinet()
  const runsClinic = Boolean(user?.managedClinics.length)
  const { profile, memberships } = cabinet
  const specializations = useGraphQL<SpecializationsQuery>(keys.specializations, SPECIALIZATIONS, undefined, {
    staleTime: Infinity,
    enabled: signedIn,
  }).data?.specializations ?? []
  const upsert = useGraphQLMutation<UpsertDentistProfileMutation, UpsertDentistProfileMutationVariables>(
    UPSERT_DENTIST_PROFILE,
    CABINET_STALE,
  )
  const respond = useGraphQLMutation<RespondMembershipMutation, RespondMembershipMutationVariables>(RESPOND_MEMBERSHIP, [
    ...CABINET_STALE,
    keys.mySchedule,
  ])

  const [years, setYears] = useState('')
  const [bio, setBio] = useState('')
  const [chosen, setChosen] = useState<string[]>([])
  const [error, setError] = useState<string | null>(null)
  const [saved, setSaved] = useState(false)
  const [busy, setBusy] = useState(false)

  // The form starts from what is saved, once it has loaded.
  const profileId = profile?.id
  useEffect(() => {
    if (!profile) return
    setYears(profile.yearsOfExperience == null ? '' : String(profile.yearsOfExperience))
    setBio(profile.bio ?? '')
    setChosen(profile.specializations.map((item) => item.id))
  }, [profileId])

  if (!signedIn) return <SignInFirst />
  // Not the empty "create" form for a profile that has not loaded yet.
  if (cabinet.isPending) return <Stack.Screen options={{ title: text.doctorProfile }} />

  const toggle = (id: string) =>
    setChosen((current) => (current.includes(id) ? current.filter((item) => item !== id) : [...current, id]))

  const save = async () => {
    setBusy(true)
    setError(null)
    setSaved(false)
    const trimmed = years.trim()
    const data = await upsert
      .mutateAsync({
        input: {
          bio: bio.trim() || undefined,
          yearsOfExperience: trimmed ? Number.parseInt(trimmed, 10) : undefined,
          specializationIds: chosen,
        },
      })
      .catch(() => null)
    setBusy(false)
    const result = data?.upsertDentistProfile
    if (!result) return setError(text.failed)
    const problem = describeErrors(result.errors, copy)
    if (problem) return setError(problem)
    setSaved(true)
  }

  const mine = memberships.filter((membership) => profile && membership.dentistProfile.id === profile.id)
  const answer = (id: string, approve: boolean) => respond.mutateAsync({ input: { id, approve } }).catch(() => null)

  return (
    <FormScroll contentContainerStyle={formStyles.screen}>
      <Stack.Screen options={{ title: text.doctorProfile }} />

      {profile ? (
        <Badge label={text.moderation[profile.status] ?? profile.status} tone={moderationTone(profile.status)} />
      ) : (
        <Text style={formStyles.lead}>{text.doctor.lead}</Text>
      )}

      <Field
        label={text.doctor.years}
        value={years}
        onChangeText={(value) => setYears(value.replace(/\D/g, ''))}
        keyboardType="number-pad"
        maxLength={2}
        testID="doctor-years"
      />
      <Field
        label={text.doctor.bio}
        value={bio}
        onChangeText={setBio}
        placeholder={text.doctor.bioPlaceholder}
        multiline
        testID="doctor-bio"
      />
      <Text style={formStyles.title}>{text.doctor.specializations}</Text>
      <View style={formStyles.row}>
        {specializations.map((item) => (
          <Chip key={item.id} label={item.name} on={chosen.includes(item.id)} onPress={() => toggle(item.id)} />
        ))}
      </View>

      {error ? <Text style={formStyles.error}>{error}</Text> : null}
      {saved ? <Text style={formStyles.saved}>✓ {text.saved}</Text> : null}
      <Button label={profile ? text.save : text.doctor.create} onPress={save} busy={busy} testID="doctor-save" />

      {profile ? (
        <>
          <Section title={text.doctor.onSite}>
            <Text style={formStyles.link} onPress={() => openSitePage('/account/procedures', locale)}>
              {text.doctor.procedures} ›
            </Text>
            <Text style={formStyles.link} onPress={() => openSitePage('/account/photo', locale)}>
              {text.doctor.photo} ›
            </Text>
            <Text style={formStyles.link} onPress={() => openSitePage('/account/details', locale)}>
              {text.doctor.details} ›
            </Text>
            <Text style={formStyles.link} onPress={() => openSitePage('/account/cases', locale)}>
              {text.doctor.cases} ›
            </Text>
          </Section>

          <Section title={text.doctor.clinics}>
            {mine.length ? (
              mine.map((membership) => (
                <View key={membership.id} style={formStyles.card} testID="doctor-membership">
                  {membership.status === 'pending_dentist' ? <Text style={formStyles.muted}>{text.doctor.invitation}</Text> : null}
                  <Text style={formStyles.title}>{membership.clinic.name}</Text>
                  <Text style={formStyles.muted}>{text.doctor.status[membership.status] ?? membership.status}</Text>
                  {membership.status === 'pending_dentist' ? (
                    <View style={formStyles.row}>
                      <Button label={text.doctor.accept} onPress={() => answer(membership.id, true)} busy={respond.isPending} />
                      <Button label={text.doctor.decline} kind="secondary" onPress={() => answer(membership.id, false)} busy={respond.isPending} />
                    </View>
                  ) : null}
                </View>
              ))
            ) : (
              <Text style={formStyles.muted}>{text.doctor.noClinics}</Text>
            )}
            {runsClinic ? null : (
              <Text style={formStyles.muted}>
                {text.doctor.ownClinic}{' '}
                <Text style={formStyles.link} onPress={() => router.push('/clinics/new')} testID="doctor-own-clinic">
                  {text.doctor.ownClinicAction}
                </Text>
              </Text>
            )}
          </Section>
        </>
      ) : null}
    </FormScroll>
  )
}
