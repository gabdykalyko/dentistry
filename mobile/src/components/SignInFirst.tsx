import { Redirect, usePathname } from 'expo-router'

// A screen that needs an account, opened by someone signed out (a link from
// the site, an old /account bookmark): sign in, then come back to it rather
// than to the start.
export function SignInFirst() {
  const pathname = usePathname()
  return <Redirect href={{ pathname: '/login', params: { next: pathname } }} />
}
