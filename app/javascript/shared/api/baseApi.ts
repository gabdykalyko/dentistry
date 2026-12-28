import { createApi } from '@reduxjs/toolkit/query/react'
import { graphqlRequestBaseQuery } from '@rtk-query/graphql-request-base-query'

import { TAG_TYPES } from '@shared/api/tags'

const getCsrfToken = (): string | null => {
  const meta = document.querySelector('meta[name="csrf-token"]')
  return meta?.getAttribute('content') || null
}

const getGraphqlUrl = (): string => new URL('/graphql', window.location.origin).toString()

export const api = createApi({
  reducerPath: 'api',
  tagTypes: TAG_TYPES,
  baseQuery: graphqlRequestBaseQuery({
    url: getGraphqlUrl(),
    prepareHeaders: (headers) => {
      headers.set('X-Locale', document.documentElement.lang === 'kk' ? 'kk' : 'ru')
      const csrfToken = getCsrfToken()
      if (csrfToken) {
        headers.set('X-CSRF-Token', csrfToken)
      }
      return headers
    },
  }),
  endpoints: () => ({}),
})

export const baseApi = api
