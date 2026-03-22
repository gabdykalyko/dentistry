import React from 'react'
import { Provider } from 'react-redux'
import { Header } from '@widgets/Header'
import { ModalProvider } from '@app/providers/ModalProvider'
import { Modals } from '@app/components/Modals'
import { HomePage } from '@pages/HomePage/HomePage'
import { DentistsPage } from '@pages/DentistsPage/DentistsPage'
import { DentistProfilePage } from '@pages/DentistProfilePage/DentistProfilePage'
import { ClinicsPage } from '@pages/ClinicsPage/ClinicsPage'
import { ClinicProfilePage } from '@pages/ClinicProfilePage/ClinicProfilePage'
import { ProceduresPage } from '@pages/ProceduresPage/ProceduresPage'
import { AccountPage } from '@pages/AccountPage/AccountPage'
import { ModerationPage } from '@pages/ModerationPage/ModerationPage'
import { store } from '@app/store'

const AppContent: React.FC = () => {
  const pathname = window.location.pathname
  const dentistMatch = pathname.match(/^\/dentists\/([^/]+)$/)
  const clinicMatch = pathname.match(/^\/clinics\/([^/]+)$/)
  const dentistId = dentistMatch?.[1]
  const clinicId = clinicMatch?.[1]

  return (
    <div className="min-h-screen bg-gray-50">
      <Header />
      {pathname === '/admin/moderation' ? (
        <ModerationPage />
      ) : pathname === '/account' ? (
        <AccountPage />
      ) : pathname === '/dentists' ? (
        <DentistsPage />
      ) : pathname === '/clinics' ? (
        <ClinicsPage />
      ) : pathname === '/procedures' ? (
        <ProceduresPage />
      ) : dentistId ? (
        <DentistProfilePage dentistId={dentistId} />
      ) : clinicId ? (
        <ClinicProfilePage clinicId={clinicId} />
      ) : (
        <HomePage />
      )}
      <Modals />
    </div>
  )
}

export const App: React.FC = () => {
  return (
    <Provider store={store}>
      <ModalProvider>
        <AppContent />
      </ModalProvider>
    </Provider>
  )
}
