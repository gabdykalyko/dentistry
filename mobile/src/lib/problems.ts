// The same problems the site's home page offers ("Что беспокоит?"), mapped the
// same way (HomeController::PROBLEMS): a procedure when the catalogue has it,
// otherwise the speciality that treats it. Keep the two lists in step.
export const PROBLEMS: Array<{ key: string; specialization?: string; service?: string }> = [
  { key: 'toothache', specialization: 'terapevt' },
  { key: 'extraction', specialization: 'hirurg' },
  { key: 'implant', service: 'ustanovka-implanta', specialization: 'implantolog' },
  { key: 'bite', specialization: 'ortodont' },
  { key: 'gums', specialization: 'parodontolog' },
  { key: 'cleaning', service: 'professionalnaya-chistka-zubov', specialization: 'parodontolog' },
  { key: 'child', specialization: 'detskiy-stomatolog' },
  { key: 'crown', specialization: 'ortoped' },
]

export type SearchFilter = { label: string; specializationSlug?: string; serviceSlug?: string }

export function problemFilters(
  labels: Record<string, string>,
  specializations: Set<string>,
  services: Set<string>,
): SearchFilter[] {
  return PROBLEMS.flatMap((problem): SearchFilter[] => {
    if (problem.service && services.has(problem.service)) return [{ label: labels[problem.key], serviceSlug: problem.service }]
    if (problem.specialization && specializations.has(problem.specialization))
      return [{ label: labels[problem.key], specializationSlug: problem.specialization }]
    return []
  })
}
