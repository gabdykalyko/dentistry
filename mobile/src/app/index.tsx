import { Redirect } from 'expo-router'

import { useSession } from '@/lib/session'

// Nothing to show here: the token decides where the app opens.
export default function Index() {
  const { ready, token } = useSession()
  if (!ready) return null

  return <Redirect href={token ? '/inbox' : '/login'} />
}
