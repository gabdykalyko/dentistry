import { TabStack } from '@/components/TabStack'
import { useSession } from '@/lib/session'

export default function Layout() {
  const { copy } = useSession()

  return <TabStack title={copy.tabs.profile} />
}
