import tailwindcss from '@tailwindcss/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

export default defineConfig({
  plugins: [react(), tailwindcss()],
  server: {
    host: '127.0.0.1',
    port: 5173,
    strictPort: true,
    // Flutter builds live beside the web app; watching them causes endless reloads.
    watch: {
      ignored: [
        '**/flutter_app/**',
        '**/backups/**',
        '**/releases/**',
        '**/.dart_tool/**',
        '**/build/**',
      ],
    },
  },
})
