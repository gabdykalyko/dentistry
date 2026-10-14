import { Linking, StyleSheet, Text } from 'react-native'

import { API_URL } from '@/api/client'
import { useSession } from '@/lib/session'
import { colors } from '@/lib/theme'

// Under the button that books: pressing it accepts the terms and gives consent
// to processing, which the server records with the booking (Legal::VERSION).
// The documents open on the site, in the app's language.
export function LegalNote() {
  const { copy, locale } = useSession()
  const open = (page: 'terms' | 'consent') => Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}/${page}`)

  return (
    <Text style={styles.note}>
      {copy.legal.before}
      <Text style={styles.link} onPress={() => open('terms')} accessibilityRole="link">
        {copy.legal.terms}
      </Text>
      {copy.legal.and}
      <Text style={styles.link} onPress={() => open('consent')} accessibilityRole="link">
        {copy.legal.consent}
      </Text>
      {copy.legal.after}
    </Text>
  )
}

const styles = StyleSheet.create({
  note: { fontSize: 12, lineHeight: 18, color: colors.inkFaint },
  link: { textDecorationLine: 'underline' },
})
