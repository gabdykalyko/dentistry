import React from 'react'
import ReactDOM from 'react-dom/client'
import '@app/index.css'
import { App } from '@app/App'

const root = document.getElementById('root')
if (root) {
  ReactDOM.createRoot(root).render(
    <React.StrictMode>
      <App />
    </React.StrictMode>
  )
}