import { useEffect } from 'react'
import { ActivityIndicator } from 'react-native'

import { useSession } from '@/lib/session'
import { colors } from '@/lib/theme'

// In a browser a new case is the site's own form (/account/cases/new): the
// same cookie session, photos cleaned on the server, and it works without
// JavaScript. The phone apps upload through POST /api/cases with the camera.
export default function NewCaseOnTheSite() {
  const { locale } = useSession()

  useEffect(() => {
    window.location.assign(`${locale === 'kk' ? '/kk' : ''}/account/cases/new`)
  }, [locale])

  return <ActivityIndicator color={colors.pine} style={{ marginTop: 48 }} />
}
