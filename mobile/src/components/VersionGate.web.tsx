import type { ReactNode } from 'react'

// The web build is always the version the server ships (it lives in the same
// image), so there is nothing to update and no store to send anyone to.
export function VersionGate({ children }: { children: ReactNode }) {
  return <>{children}</>
}
