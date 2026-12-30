import { useState } from 'react'
import { RefreshControl } from 'react-native'

import { colors } from '@/lib/theme'

// The spinner shows only for a pull: a refetch on focus stays quiet.
export function usePullToRefresh(reload: () => Promise<unknown>) {
  const [refreshing, setRefreshing] = useState(false)
  const onRefresh = () => {
    setRefreshing(true)
    void reload().finally(() => setRefreshing(false))
  }

  return <RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor={colors.pine} />
}
