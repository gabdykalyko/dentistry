import { defineConfig } from 'vite'
import { fileURLToPath } from 'url'
import { dirname, resolve } from 'path'
import RubyPlugin from 'vite-plugin-ruby'
import react from '@vitejs/plugin-react'

const __filename = fileURLToPath(import.meta.url)
const __dirname = dirname(__filename)

export default defineConfig({
  plugins: [
    RubyPlugin(),
    react(),
  ],
  resolve: {
    alias: {
      '@app': resolve(__dirname, './app/javascript/app'),
      '@pages': resolve(__dirname, './app/javascript/pages'),
      '@widgets': resolve(__dirname, './app/javascript/widgets'),
      '@shared': resolve(__dirname, './app/javascript/shared'),
    }
  }
})
