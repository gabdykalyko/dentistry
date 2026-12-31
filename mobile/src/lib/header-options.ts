// The header of a tab, with the system's large title on iOS. iOS gets no
// background of its own: on iOS 26 a header painted any colour (headerStyle or
// headerLargeStyle) draws over the large title and leaves an empty strip where
// it should be. The page's colour shows through from `contentStyle`.
export function tabHeaderOptions(os: string, title: string, colors: { canvas: string; ink: string }) {
  const ios = os === 'ios'

  return {
    title,
    headerLargeTitle: ios,
    ...(ios ? {} : { headerStyle: { backgroundColor: colors.canvas } }),
    headerTintColor: colors.ink,
    headerShadowVisible: false,
    headerLargeTitleShadowVisible: false,
    contentStyle: { backgroundColor: colors.canvas },
  }
}
