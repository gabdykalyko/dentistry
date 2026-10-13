import type { DentistDetailQuery } from '@/api/generated/types'

type Photo = NonNullable<DentistDetailQuery['dentistDetail']>['cases'][number]['photos'][number]

// The same grouping as the site (DentistCase#photo_layout): for each view that
// has both, the first before and the last after side by side; the stages in
// between; whatever is left.
export function photoLayout(photos: Photo[]) {
  const views = [...new Set(photos.map((photo) => photo.view))]
  const comparisons = views.flatMap((view) => {
    const shots = photos.filter((photo) => photo.view === view)
    const before = shots.find((photo) => photo.stage === 'before')
    const after = [...shots].reverse().find((photo) => photo.stage === 'after')
    return before && after ? [{ view, before, after }] : []
  })
  const paired = new Set(comparisons.flatMap(({ before, after }) => [before, after]))
  const during = photos.filter((photo) => photo.stage === 'during')
  const rest = photos.filter((photo) => !paired.has(photo) && photo.stage !== 'during')

  return { comparisons, during, rest }
}
