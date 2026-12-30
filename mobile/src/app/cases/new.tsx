import * as ImagePicker from 'expo-image-picker'
import { Stack, router } from 'expo-router'
import { useState } from 'react'
import { Image, Linking, Pressable, ScrollView, StyleSheet, Switch, Text, TextInput, View } from 'react-native'

import { KEYBOARD_DONE } from '@/components/KeyboardDone'
import { FormScroll } from '@/components/FormScroll'
import { API_URL, NetworkError } from '@/api/client'
import { keys, queryClient, useGraphQL } from '@/api/query'
import { SERVICES } from '@/api/documents'
import type { ServicesQuery } from '@/api/generated/types'
import { type CaseDraft, type DraftPhoto, STAGES, VIEWS, shrink, submitCase } from '@/lib/cases'
import { notify } from '@/lib/dialog'
import { succeeded } from '@/lib/haptics'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Service = ServicesQuery['services'][number]

// The first photo is a before, the next an after, then before again: the
// natural order to shoot pairs in. Either can be changed on the photo.
const nextStage = (photos: DraftPhoto[]): DraftPhoto['stage'] => (photos.length % 2 === 0 ? 'before' : 'after')

export default function NewCase() {
  const { signedIn, copy, locale } = useSession()
  const services: Service[] = useGraphQL<ServicesQuery>(keys.services, SERVICES, undefined, { staleTime: Infinity }).data?.services ?? []
  const [choosingService, setChoosingService] = useState(false)
  const [draft, setDraft] = useState<CaseDraft>({
    title: '', description: '', serviceId: null, visitsCount: '', consent: false, photos: [],
  })
  const [errors, setErrors] = useState<string[]>([])
  const [busy, setBusy] = useState(false)

  const update = (patch: Partial<CaseDraft>) => setDraft((current) => ({ ...current, ...patch }))
  const updatePhoto = (index: number, patch: Partial<DraftPhoto>) =>
    update({ photos: draft.photos.map((photo, at) => (at === index ? { ...photo, ...patch } : photo)) })

  const addPhotos = async (source: 'camera' | 'library') => {
    if (source === 'camera') {
      const permission = await ImagePicker.requestCameraPermissionsAsync()
      if (!permission.granted) return notify(copy.cases.noCamera)
    }
    const options: ImagePicker.ImagePickerOptions = { mediaTypes: ['images'], quality: 1, allowsMultipleSelection: source === 'library' }
    const result = source === 'camera' ? await ImagePicker.launchCameraAsync(options) : await ImagePicker.launchImageLibraryAsync(options)
    if (result.canceled) return

    const added: DraftPhoto[] = []
    for (const asset of result.assets) {
      const uri = await shrink(asset.uri, asset.width, asset.height)
      added.push({ uri, stage: nextStage([...draft.photos, ...added]), view: 'front' })
    }
    update({ photos: [...draft.photos, ...added] })
  }

  const submit = async () => {
    if (!signedIn) return
    setBusy(true)
    setErrors([])
    try {
      const result = await submitCase(draft, locale)
      if ('status' in result) {
        await queryClient.invalidateQueries({ queryKey: keys.myOverview })
        succeeded()
        notify(result.status === 'approved' ? copy.cases.sentApproved : copy.cases.sentPending)
        router.back()
      } else {
        setErrors(result.errors.length ? result.errors : [copy.cases.failed])
      }
    } catch (failure) {
      setErrors([failure instanceof NetworkError ? copy.errors.network : copy.cases.failed])
    } finally {
      setBusy(false)
    }
  }

  const service = services.find((candidate) => candidate.id === draft.serviceId)

  return (
    <FormScroll contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: copy.cases.title }} />

      <View style={styles.notice}>
        <Text style={styles.noticeText}>{copy.cases.rules}</Text>
        <Pressable onPress={() => Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}/cases/rules`)} accessibilityRole="link">
          <Text style={styles.link}>{copy.cases.fullRules}</Text>
        </Pressable>
      </View>

      <Text style={styles.label}>{copy.cases.photos}</Text>
      <Text style={styles.hint}>{copy.cases.photosHint}</Text>
      {draft.photos.map((photo, index) => (
        <View key={photo.uri} style={styles.photo}>
          <Image source={{ uri: photo.uri }} style={styles.thumb} accessibilityIgnoresInvertColors />
          <View style={styles.photoControls}>
            <Chips
              values={STAGES}
              selected={photo.stage}
              label={(value) => copy.stages[value]}
              onSelect={(stage) => updatePhoto(index, { stage })}
            />
            <Chips
              values={VIEWS}
              selected={photo.view}
              label={(value) => copy.views[value]}
              onSelect={(view) => updatePhoto(index, { view })}
            />
            <Pressable onPress={() => update({ photos: draft.photos.filter((_, at) => at !== index) })} accessibilityRole="button" hitSlop={8}>
              <Text style={styles.remove}>{copy.cases.remove}</Text>
            </Pressable>
          </View>
        </View>
      ))}
      <View style={styles.row}>
        <Button label={copy.cases.takePhoto} onPress={() => addPhotos('camera')} />
        <Button label={copy.cases.pickPhoto} onPress={() => addPhotos('library')} />
      </View>

      <Text style={styles.label}>{copy.cases.procedure}</Text>
      <Pressable style={styles.input} onPress={() => setChoosingService(!choosingService)} accessibilityRole="button">
        <Text style={styles.inputText}>{service?.name ?? copy.cases.noProcedure}</Text>
      </Pressable>
      {choosingService
        ? services.map((candidate) => (
            <Pressable
              key={candidate.id}
              style={styles.option}
              accessibilityRole="button"
              accessibilityState={{ selected: candidate.id === draft.serviceId }}
              onPress={() => {
                update({ serviceId: candidate.id })
                setChoosingService(false)
              }}
            >
              <Text style={styles.inputText}>{candidate.name}</Text>
              <Text style={styles.hint}>{candidate.category}</Text>
            </Pressable>
          ))
        : null}

      <Text style={styles.label}>{copy.cases.name}</Text>
      <TextInput
        style={styles.input}
        value={draft.title}
        onChangeText={(title) => update({ title })}
        accessibilityLabel={copy.cases.name}
        placeholder={copy.cases.namePlaceholder}
        placeholderTextColor={colors.inkFaint}
        maxLength={120}
      />

      <Text style={styles.label}>{copy.cases.description}</Text>
      <TextInput
        style={[styles.input, styles.multiline]}
        value={draft.description}
        onChangeText={(description) => update({ description })}
        accessibilityLabel={copy.cases.description}
        inputAccessoryViewID={KEYBOARD_DONE}
        multiline
      />

      <Text style={styles.label}>{copy.cases.visits}</Text>
      <TextInput
        style={[styles.input, styles.short]}
        value={draft.visitsCount}
        onChangeText={(visitsCount) => update({ visitsCount: visitsCount.replace(/\D/g, '') })}
        keyboardType="number-pad"
        inputAccessoryViewID={KEYBOARD_DONE}
        accessibilityLabel={copy.cases.visits}
      />

      <View style={styles.consent}>
        <Switch
          value={draft.consent}
          onValueChange={(consent) => update({ consent })}
          trackColor={{ true: colors.pine, false: colors.line }}
          accessibilityLabel={copy.cases.consent}
        />
        <Text style={styles.consentText}>{copy.cases.consent}</Text>
      </View>

      {errors.map((error) => (
        <Text key={error} style={styles.error} accessibilityRole="alert">
          {error}
        </Text>
      ))}

      <Pressable
        style={({ pressed }) => [styles.primary, (pressed || busy) && styles.primaryPressed]}
        onPress={submit}
        disabled={busy}
        accessibilityRole="button"
      >
        <Text style={styles.primaryText}>{busy ? copy.cases.sending : copy.cases.submit}</Text>
      </Pressable>
    </FormScroll>
  )
}

function Chips<T extends string>({
  values,
  selected,
  label,
  onSelect,
}: {
  values: readonly T[]
  selected: T
  label: (value: T) => string
  onSelect: (value: T) => void
}) {
  return (
    <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.chips}>
      {values.map((value) => (
        <Pressable
          key={value}
          onPress={() => onSelect(value)}
          style={[styles.chip, value === selected && styles.chipActive]}
          accessibilityRole="button"
          accessibilityState={{ selected: value === selected }}
        >
          <Text style={[styles.chipText, value === selected && styles.chipTextActive]}>{label(value)}</Text>
        </Pressable>
      ))}
    </ScrollView>
  )
}

function Button({ label, onPress }: { label: string; onPress: () => void }) {
  return (
    <Pressable style={({ pressed }) => [styles.secondary, pressed && styles.secondaryPressed]} onPress={onPress} accessibilityRole="button">
      <Text style={styles.secondaryText}>{label}</Text>
    </Pressable>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(2), paddingBottom: space(12) },
  notice: { padding: space(4), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.sand, gap: space(2) },
  noticeText: { color: colors.inkSoft, fontSize: 14, lineHeight: 20 },
  link: { color: colors.pine, fontSize: 14, fontWeight: '500' },
  label: { marginTop: space(4), fontSize: 14, color: colors.inkSoft },
  hint: { fontSize: 13, color: colors.inkFaint },
  photo: { flexDirection: 'row', gap: space(3), paddingVertical: space(2), borderBottomWidth: 1, borderBottomColor: colors.line },
  thumb: { width: 84, height: 84, borderRadius: radius.md, backgroundColor: colors.sand },
  photoControls: { flex: 1, gap: space(2) },
  chips: { gap: space(1.5) },
  chip: { paddingHorizontal: space(3), paddingVertical: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg },
  chipActive: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  chipText: { fontSize: 13, color: colors.inkSoft },
  chipTextActive: { color: colors.pineStrong, fontWeight: '600' },
  remove: { fontSize: 13, color: colors.danger },
  row: { flexDirection: 'row', gap: space(3), marginTop: space(2) },
  input: {
    minHeight: 48,
    justifyContent: 'center',
    paddingHorizontal: space(4),
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
    fontSize: 16,
    color: colors.ink,
  },
  inputText: { fontSize: 16, color: colors.ink },
  multiline: { minHeight: 96, paddingTop: space(3), textAlignVertical: 'top' },
  short: { width: 96 },
  option: { padding: space(3), borderBottomWidth: 1, borderBottomColor: colors.line },
  consent: { flexDirection: 'row', alignItems: 'center', gap: space(3), marginTop: space(5) },
  consentText: { flex: 1, fontSize: 14, color: colors.ink, lineHeight: 20 },
  error: { color: colors.danger, fontSize: 14 },
  primary: { marginTop: space(5), minHeight: 50, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
  secondary: {
    flex: 1,
    minHeight: 46, paddingVertical: space(2),
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
  },
  secondaryPressed: { backgroundColor: colors.sand },
  secondaryText: { fontSize: 16, color: colors.ink },
})
