import { defineConfig } from 'vite'

export default defineConfig(({ mode }) => ({
  build: { outDir: mode === 'demo' ? 'dist-demo' : 'dist' }
}))
