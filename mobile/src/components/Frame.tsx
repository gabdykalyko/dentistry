import type { ReactNode } from 'react'

// The app's outer frame. A phone fills its screen; the web build centres a
// column on a wide one (Frame.web.tsx).
export function Frame({ children }: { children: ReactNode }) {
  return <>{children}</>
}
