import { Redirect, Stack, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { StyleSheet, Text, View } from 'react-native'

import { FormScroll } from '@/components/FormScroll'
import { useGraphQLMutation } from '@/api/query'
import { REMOVE_CLINIC_SERVICE, REMOVE_MEMBERSHIP, RESPOND_MEMBERSHIP, UPDATE_CLINIC, UPSERT_CLINIC_SERVICE } from '@/api/documents'
import type {
  RemoveClinicServiceMutation,
  RemoveClinicServiceMutationVariables,
  RemoveMembershipMutation,
  RemoveMembershipMutationVariables,
  RespondMembershipMutation,
  RespondMembershipMutationVariables,
  UpdateClinicMutation,
  UpdateClinicMutationVariables,
  UpsertClinicServiceMutation,
  UpsertClinicServiceMutationVariables,
} from '@/api/generated/types'
import { ClinicForm } from '@/components/cabinet/ClinicForm'
import { Badge, Button, Field, Section, formStyles, moderationTone } from '@/components/cabinet/Form'
import { ServicePicker, type Variant } from '@/components/cabinet/ServicePicker'
import { SignInFirst } from '@/components/SignInFirst'
import { CABINET_STALE, type ManagedClinic, type Membership, describeErrors, useCabinet } from '@/lib/cabinet'
import { ask } from '@/lib/dialog'
import { priceLine } from '@/lib/format'
import { useSession } from '@/lib/session'
import { openSitePage } from '@/lib/site'
import { colors, space } from '@/lib/theme'

// One clinic its admin runs: the prices by procedure, the team (who works
// here, who asks to join), and the card patients see.
export default function ClinicScreen() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const { signedIn, copy, locale } = useSession()
  const text = copy.cabinet
  const { clinics, memberships, isPending } = useCabinet()
  const update = useGraphQLMutation<UpdateClinicMutation, UpdateClinicMutationVariables>(UPDATE_CLINIC, CABINET_STALE)
  const clinic = clinics.find((item) => item.id === id)

  if (!signedIn) return <SignInFirst />
  if (isPending) return <Stack.Screen options={{ title: '' }} />
  if (!clinic) return <Redirect href="/clinics" />

  return (
    <FormScroll contentContainerStyle={formStyles.screen}>
      <Stack.Screen options={{ title: clinic.name }} />
      <Badge label={text.moderation[clinic.status] ?? clinic.status} tone={moderationTone(clinic.status)} />
      {clinic.status === 'rejected' ? (
        <Text style={formStyles.error}>
          {[text.clinic.rejected, clinic.rejectionReason].filter(Boolean).join('\n')}
        </Text>
      ) : null}
      {clinic.status === 'approved' ? (
        <Text style={formStyles.link} onPress={() => openSitePage(`/clinic/${clinic.id}`, locale)}>
          {text.clinic.publicPage} ›
        </Text>
      ) : null}

      <Text style={formStyles.link} onPress={() => openSitePage(`/account/clinics/${clinic.id}#hours`, locale)}>
        {text.clinic.hoursOnSite} ›
      </Text>

      <Services clinic={clinic} />
      <Team memberships={memberships.filter((item) => item.clinic.id === clinic.id)} />
      <Text style={formStyles.link} onPress={() => openSitePage(`/account/clinics/${clinic.id}#team`, locale)}>
        {text.clinic.teamOnSite} ›
      </Text>

      <Section title={text.clinic.admins}>
        <Text style={formStyles.link} onPress={() => openSitePage(`/account/clinics/${clinic.id}#admins`, locale)}>
          {text.clinic.adminsOnSite} ›
        </Text>
      </Section>

      <Section title={text.clinic.card}>
        <ClinicForm
          key={clinic.id}
          initial={{
            name: clinic.name,
            city: clinic.city,
            address: clinic.address,
            phone: clinic.phone,
            email: clinic.email,
            whatsapp: clinic.whatsapp ?? '',
            description: clinic.description ?? '',
          }}
          submitLabel={text.save}
          submit={async (card) => {
            // An empty WhatsApp is sent as empty: that is how it is removed.
            const data = await update
              .mutateAsync({ input: { id: clinic.id, ...card, description: card.description || undefined } })
              .catch(() => null)
            return data?.updateClinic?.errors ?? null
          }}
        />
      </Section>
    </FormScroll>
  )
}


// The clinic's prices: what it does, from how much. Adding a procedure that is
// already listed changes its price (the server keeps one per variant).
function Services({ clinic }: { clinic: ManagedClinic }) {
  const { copy } = useSession()
  const text = copy.cabinet
  const upsert = useGraphQLMutation<UpsertClinicServiceMutation, UpsertClinicServiceMutationVariables>(UPSERT_CLINIC_SERVICE, CABINET_STALE)
  const remove = useGraphQLMutation<RemoveClinicServiceMutation, RemoveClinicServiceMutationVariables>(REMOVE_CLINIC_SERVICE, CABINET_STALE)
  const [variant, setVariant] = useState<Variant | null>(null)
  const [from, setFrom] = useState('')
  const [to, setTo] = useState('')
  const [notes, setNotes] = useState('')
  const [error, setError] = useState<string | null>(null)
  const digits = (value: string) => value.replace(/\D/g, '')
  const amount = (value: string) => (value ? Number(value) : undefined)

  const add = async () => {
    setError(null)
    if (!variant) return setError(text.errorCodes.SERVICE_VARIANT_NOT_FOUND)
    const data = await upsert
      .mutateAsync({
        input: { clinicId: clinic.id, serviceVariantId: variant.id, priceFrom: amount(from), priceTo: amount(to), notes: notes.trim() || undefined },
      })
      .catch(() => null)
    const result = data?.upsertClinicService
    if (!result) return setError(text.failed)
    const problem = describeErrors(result.errors, copy)
    if (problem) return setError(problem)
    setVariant(null)
    setFrom('')
    setTo('')
    setNotes('')
  }

  const drop = async (id: string, name: string) => {
    const sure = await ask(text.clinic.removeServiceTitle, name, { keep: text.clinic.keep, confirm: text.clinic.remove })
    if (!sure) return
    const data = await remove.mutateAsync({ input: { id } }).catch(() => null)
    if (!data?.removeClinicService?.success) setError(text.failed)
  }

  return (
    <Section title={text.clinic.services}>
      {clinic.services.length ? (
        clinic.services.map((service) => (
          <View key={service.id} style={styles.line} testID="clinic-service">
            <View style={styles.lineText}>
              <Text style={formStyles.title}>
                {[service.service.name, service.serviceVariant?.name].filter(Boolean).join(' · ')}
              </Text>
              <Text style={styles.price}>{priceLine(service.priceFrom, service.priceTo, text.clinic)}</Text>
              {service.notes ? <Text style={formStyles.muted}>{service.notes}</Text> : null}
            </View>
            <Text style={styles.remove} onPress={() => drop(service.id, [service.service.name, service.serviceVariant?.name].filter(Boolean).join(' · '))} accessibilityRole="button">
              {text.clinic.remove}
            </Text>
          </View>
        ))
      ) : (
        <Text style={formStyles.muted}>{text.clinic.noServices}</Text>
      )}

      <View style={formStyles.card}>
        <ServicePicker value={variant} onChange={setVariant} />
        {variant ? (
          <>
            <View style={styles.prices}>
              <View style={styles.price1}>
                <Field label={text.clinic.priceFrom} value={from} onChangeText={(value) => setFrom(digits(value))} keyboardType="number-pad" testID="service-from" />
              </View>
              <View style={styles.price1}>
                <Field label={text.clinic.priceTo} value={to} onChangeText={(value) => setTo(digits(value))} keyboardType="number-pad" testID="service-to" />
              </View>
            </View>
            <Field label={text.clinic.notes} value={notes} onChangeText={setNotes} maxLength={120} />
          </>
        ) : null}
        {error ? <Text style={formStyles.error}>{error}</Text> : null}
        {variant ? <Button label={text.clinic.addService} onPress={add} busy={upsert.isPending} testID="service-add" /> : null}
      </View>
    </Section>
  )
}

// Who works at the clinic, and who is waiting: a doctor asking to join waits
// for the clinic; an invited doctor answers from their own profile.
function Team({ memberships }: { memberships: Membership[] }) {
  const { copy } = useSession()
  const text = copy.cabinet.clinic
  const respond = useGraphQLMutation<RespondMembershipMutation, RespondMembershipMutationVariables>(RESPOND_MEMBERSHIP, CABINET_STALE)
  const remove = useGraphQLMutation<RemoveMembershipMutation, RemoveMembershipMutationVariables>(REMOVE_MEMBERSHIP, CABINET_STALE)
  const active = memberships.filter((item) => item.status === 'active')
  const waiting = memberships.filter((item) => item.status === 'pending_clinic' || item.status === 'pending_dentist')

  const removeMember = async (membership: Membership) => {
    const sure = await ask(text.removeConfirmTitle, `${membership.dentistProfile.fullName}. ${text.removeConfirm}`, {
      keep: text.keep,
      confirm: text.removeMember,
    })
    if (sure) await remove.mutateAsync({ input: { id: membership.id } }).catch(() => null)
  }
  const answer = (id: string, approve: boolean) => respond.mutateAsync({ input: { id, approve } }).catch(() => null)

  return (
    <Section title={text.team}>
      {[...waiting, ...active].length ? null : <Text style={formStyles.muted}>{text.noTeam}</Text>}
      {waiting.map((membership) => (
        <View key={membership.id} style={formStyles.card} testID="team-waiting">
          <Text style={formStyles.title}>{membership.dentistProfile.fullName}</Text>
          <Text style={formStyles.muted}>{text.status[membership.status] ?? membership.status}</Text>
          {membership.status === 'pending_clinic' ? (
            <View style={formStyles.row}>
              <Button label={text.approve} onPress={() => answer(membership.id, true)} busy={respond.isPending} />
              <Button label={text.decline} kind="secondary" onPress={() => answer(membership.id, false)} busy={respond.isPending} />
            </View>
          ) : null}
        </View>
      ))}
      {active.map((membership) => (
        <View key={membership.id} style={styles.line} testID="team-member">
          <View style={styles.lineText}>
            <Text style={formStyles.title}>{membership.dentistProfile.fullName}</Text>
            <Text style={formStyles.muted}>{text.member}</Text>
          </View>
          <Text style={styles.remove} onPress={() => removeMember(membership)} accessibilityRole="button">
            {text.removeMember}
          </Text>
        </View>
      ))}
    </Section>
  )
}

const styles = StyleSheet.create({
  line: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    paddingVertical: space(3),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  lineText: { flex: 1, gap: space(1) },
  price: { fontSize: 15, color: colors.pineStrong },
  prices: { flexDirection: 'row', gap: space(3) },
  price1: { flex: 1 },
  remove: { fontSize: 14, color: colors.danger, paddingVertical: space(2) },
})
