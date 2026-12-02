import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'

// Configuração do Vite: aqui registramos os "plugins" que ensinam
// o Vite a entender React (JSX/TSX) e as classes do Tailwind.
export default defineConfig({
  plugins: [react(), tailwindcss()],
  // O .env fica na raiz do repositório (duas pastas acima de apps/web),
  // para termos um único arquivo de configuração no projeto todo.
  envDir: '../..',
})
