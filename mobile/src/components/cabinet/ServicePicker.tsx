import { useMemo, useState } from 'react'
import { Pressable, StyleSheet, Text, View } from 'react-native'

import { keys, useGraphQL } from '@/api/query'
import { SERVICE_VARIANTS } from '@/api/documents'
import type { ServiceVariantsQuery } from '@/api/generated/types'
import { Field } from '@/components/cabinet/Form'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

export type Variant = { id: string; label: string }

const MATCHES = 8

// Choosing one procedure variant out of the catalogue: a search box and the
// first matches under it, since a phone has no <select> worth using. Words
// match anywhere in "service · variant", in any order.
export function ServicePicker({ value, onChange }: { value: Variant | null; onChange: (variant: Variant | null) => void }) {
  const { copy } = useSession()
  const text = copy.cabinet.clinic
  const [search, setSearch] = useState('')
  const services = useGraphQL<ServiceVariantsQuery>(keys.serviceVariants, SERVICE_VARIANTS, undefined, { staleTime: Infinity })
    .data?.services
  const variants = useMemo<Variant[]>(
    () =>
      (services ?? []).flatMap((service) =>
        service.serviceVariants.map((variant) => ({ id: variant.id, label: [service.name, variant.name].filter(Boolean).join(' · ') })),
      ),
    [services],
  )
  const words = search.toLowerCase().split(/\s+/).filter(Boolean)
  const matches = words.length
    ? variants.filter((variant) => words.every((word) => variant.label.toLowerCase().includes(word))).slice(0, MATCHES)
    : []

  if (value) {
    return (
      <View style={styles.chosen}>
        <Text style={styles.chosenText}>{value.label}</Text>
        <Pressable onPress={() => onChange(null)} accessibilityRole="button" hitSlop={8}>
          <Text style={styles.change}>{text.change}</Text>
        </Pressable>
      </View>
    )
  }

  return (
    <View style={styles.box}>
      <Field label={copy.cabinet.clinic.addService} value={search} onChangeText={setSearch} placeholder={text.findService} testID="service-search" />
      {matches.map((variant) => (
        <Pressable
          key={variant.id}
          onPress={() => {
            onChange(variant)
            setSearch('')
          }}
          style={({ pressed }) => [styles.match, pressed && styles.matchPressed]}
          accessibilityRole="button"
          testID="service-match"
        >
          <Text style={styles.matchText}>{variant.label}</Text>
        </Pressable>
      ))}
    </View>
  )
}

const styles = StyleSheet.create({
  box: { gap: space(1) },
  match: { paddingVertical: space(3), paddingHorizontal: space(3), borderBottomWidth: 1, borderBottomColor: colors.line },
  matchPressed: { backgroundColor: colors.sand },
  matchText: { fontSize: 15, color: colors.ink },
  chosen: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space(3),
    padding: space(3),
    borderWidth: 1,
    borderColor: colors.pine,
    borderRadius: radius.md,
    backgroundColor: colors.pineTint,
  },
  chosenText: { flex: 1, fontSize: 15, color: colors.pineStrong },
  change: { fontSize: 14, color: colors.pine, textDecorationLine: 'underline' },
})
