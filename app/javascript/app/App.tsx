import React from 'react'
import { Provider } from 'react-redux'
import { BrowserRouter, Route, Routes } from 'react-router-dom'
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

// The route table mirrors config/routes.rb: the same addresses have to resolve
// on the server (so a direct visit or a crawler gets a real page) and here.
export const App: React.FC = () => (
  <Provider store={store}>
    <BrowserRouter>
      <ModalProvider>
        <div className="min-h-screen bg-gray-50">
          <Header />
          <Routes>
            <Route path="/" element={<HomePage />} />

            <Route path="/dentists" element={<DentistsPage />} />
            <Route path="/dentists/:citySlug" element={<DentistsPage />} />
            <Route path="/dentists/:citySlug/:specializationSlug" element={<DentistsPage />} />

            <Route path="/clinics" element={<ClinicsPage />} />
            <Route path="/clinics/:citySlug" element={<ClinicsPage />} />

            <Route path="/procedures" element={<ProceduresPage />} />
            <Route path="/procedures/:citySlug" element={<ProceduresPage />} />
            <Route path="/procedures/:citySlug/:serviceSlug" element={<ProceduresPage />} />

            <Route path="/dentist/:id" element={<DentistProfilePage />} />
            <Route path="/clinic/:id" element={<ClinicProfilePage />} />

            <Route path="/account" element={<AccountPage />} />
            <Route path="/admin/moderation" element={<ModerationPage />} />
          </Routes>
          <Modals />
        </div>
      </ModalProvider>
    </BrowserRouter>
  </Provider>
)
