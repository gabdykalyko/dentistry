import { StyleSheet, Text } from 'react-native'

import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

const TONES: Record<string, { background: string; color: string }> = {
  pending: { background: colors.warnTint, color: colors.warn },
  confirmed: { background: colors.pineTint, color: colors.pineStrong },
  completed: { background: colors.sand, color: colors.inkSoft },
  no_show: { background: colors.dangerTint, color: colors.danger },
  rejected: { background: colors.dangerTint, color: colors.danger },
  cancelled: { background: colors.sand, color: colors.inkFaint },
}

export function StatusBadge({ status }: { status: string }) {
  const { copy } = useSession()
  const tone = TONES[status] ?? TONES.completed

  return (
    <Text style={[styles.badge, { backgroundColor: tone.background, color: tone.color }]}>
      {copy.statuses[status] ?? status}
    </Text>
  )
}

const styles = StyleSheet.create({
  badge: {
    alignSelf: 'flex-start',
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderRadius: radius.lg,
    fontSize: 13,
    fontWeight: '500',
  },
})
