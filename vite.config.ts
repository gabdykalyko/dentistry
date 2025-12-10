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
      '@domains': resolve(__dirname, './app/javascript/domains'),
      '@widgets': resolve(__dirname, './app/javascript/widgets'),
      '@features': resolve(__dirname, './app/javascript/features'),
      '@entities': resolve(__dirname, './app/javascript/entities'),
      '@shared': resolve(__dirname, './app/javascript/shared'),
    }
  }
})
