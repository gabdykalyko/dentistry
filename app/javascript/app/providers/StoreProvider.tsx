import React from 'react'
import { Provider } from 'react-redux'
import { store } from '@app/store'

// The single door to the Redux store for public pages, and the only place they
// import it from. Everything behind this door is loaded on demand, so a page
// that nobody interacts with never downloads RTK Query, graphql-request or the
// generated API client — about 150 kB gzipped that every public page used to
// pay for so that two buttons in the header could open a dialog.
//
// The account app is different and imports the store directly: it is behind a
// login, it is nothing but API calls, and it has no first paint to protect.
const StoreProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <Provider store={store}>{children}</Provider>
)

export default StoreProvider
