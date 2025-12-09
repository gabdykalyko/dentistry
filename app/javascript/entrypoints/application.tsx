import React from 'react'
import ReactDOM from 'react-dom/client'
import App from '@app/App'

console.log('Vite ⚡️ Rails + React')

const root = document.getElementById('root')
if (root) {
  ReactDOM.createRoot(root).render(
    <React.StrictMode>
      <App />
    </React.StrictMode>
  )
}