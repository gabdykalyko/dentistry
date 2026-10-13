import { ImageManipulator, SaveFormat } from 'expo-image-manipulator'

import { API_URL, NetworkError } from '@/api/client'
import type { Locale } from '@/lib/copy'

export const STAGES = ['before', 'during', 'after'] as const
export const VIEWS = ['front', 'right', 'left', 'upper', 'lower', 'smile', 'xray', 'other'] as const

export type DraftPhoto = { uri: string; stage: (typeof STAGES)[number]; view: (typeof VIEWS)[number] }

// The server caps a stored photo at 2400px and re-encodes it anyway; shrinking
// it here first saves the doctor's mobile data and a slow upload.
const MAX_EDGE = 2400

export async function shrink(uri: string, width: number, height: number): Promise<string> {
  const context = ImageManipulator.manipulate(uri)
  if (Math.max(width, height) > MAX_EDGE) {
    context.resize(width >= height ? { width: MAX_EDGE } : { height: MAX_EDGE })
  }
  const image = await context.renderAsync()
  const saved = await image.saveAsync({ format: SaveFormat.JPEG, compress: 0.85 })
  return saved.uri
}

export type CaseDraft = {
  title: string
  description: string
  serviceId: string | null
  visitsCount: string
  consent: boolean
  photos: DraftPhoto[]
}

// POST /api/cases, multipart, with the Bearer token. Answers the new case's
// status, or the server's own error messages (already in `locale`).
export async function submitCase(
  token: string,
  draft: CaseDraft,
  locale: Locale,
): Promise<{ status: string } | { errors: string[] }> {
  const form = new FormData()
  form.append('locale', locale)
  form.append('consent', draft.consent ? 'true' : 'false')
  form.append('case[title]', draft.title)
  if (draft.description) form.append('case[description]', draft.description)
  if (draft.serviceId) form.append('case[service_id]', draft.serviceId)
  if (draft.visitsCount) form.append('case[visits_count]', draft.visitsCount)
  draft.photos.forEach((photo, index) => {
    form.append(`photos[${index}][stage]`, photo.stage)
    form.append(`photos[${index}][view]`, photo.view)
    // React Native's FormData takes a file as { uri, name, type }.
    form.append(`photos[${index}][image]`, { uri: photo.uri, name: `photo-${index}.jpg`, type: 'image/jpeg' } as never)
  })

  let response: Response
  try {
    response = await fetch(`${API_URL}/api/cases`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'X-Dentistry-Client': 'mobile' },
      body: form,
    })
  } catch {
    throw new NetworkError('network')
  }

  const body = (await response.json()) as { status?: string; errors?: string[] }
  return response.ok && body.status ? { status: body.status } : { errors: body.errors ?? [] }
}
