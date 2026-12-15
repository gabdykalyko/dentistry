import { Image, StyleSheet, Text, View } from 'react-native'

import { colors } from '@/lib/theme'

// "АС" for Алия Серик: what stands in for a face until there is one, as on the
// site (shared/_dentist_photo).
const initials = (name: string) =>
  name
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0] ?? '')
    .join('')
    .toUpperCase()

// A dentist's square portrait (the server crops it), or their initials on
// warm sand. Decorative: the name is always next to it.
export function Portrait({ url, name, size, rounded = size / 4 }: { url?: string | null; name: string; size: number; rounded?: number }) {
  const box = { width: size, height: size, borderRadius: rounded }
  if (url) return <Image source={{ uri: url }} style={[styles.photo, box]} accessibilityIgnoresInvertColors accessible={false} />

  return (
    <View style={[styles.empty, box]} accessible={false} importantForAccessibility="no-hide-descendants">
      <Text style={[styles.initials, { fontSize: size * 0.34 }]}>{initials(name)}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  photo: { backgroundColor: colors.sand },
  empty: { alignItems: 'center', justifyContent: 'center', backgroundColor: colors.sand },
  initials: { fontWeight: '500', color: colors.inkSoft },
})
