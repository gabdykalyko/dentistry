import { useWindowDimensions, type ViewStyle } from 'react-native'

// At the largest system sizes a name beside a portrait breaks mid-word: the
// two go one under the other. Answers the styles to add to the row and to the
// text beside the picture.
export function useStackedRow(): [ViewStyle | null, ViewStyle | null] {
  const { fontScale } = useWindowDimensions()
  if (fontScale < 1.6) return [null, null]

  return [
    { flexDirection: 'column', alignItems: 'flex-start' },
    { flex: 0, alignSelf: 'stretch' },
  ]
}
