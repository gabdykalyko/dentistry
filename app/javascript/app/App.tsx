import React from 'react'
import { Provider } from 'react-redux'
import { BrowserRouter, Route, Routes } from 'react-router-dom'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'
import { AccountPage } from '@pages/AccountPage/AccountPage'
import { store } from '@app/store'

// Everything public is rendered by Rails now; this shell is only the account
// area, which is behind a login and has nothing to be indexed. The router stays
// for the one route because the page keeps its open tab in the query string.
export const App: React.FC = () => (
  <Provider store={store}>
    <BrowserRouter>
      <ModalProvider>
        <Routes>
          <Route path="/account" element={<AccountPage />} />
        </Routes>
        <Modals />
      </ModalProvider>
    </BrowserRouter>
  </Provider>
)
