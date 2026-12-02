/// <reference types="vite/client" />

// Declara as variáveis do .env que o site usa.
// Assim o TypeScript sabe que elas existem e que são texto,
// e o editor autocompleta quando você digitar import.meta.env.
interface ImportMetaEnv {
  readonly VITE_SUPABASE_URL: string
  readonly VITE_SUPABASE_PUBLISHABLE_KEY: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
