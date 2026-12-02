import { createClient } from '@supabase/supabase-js'
import type { Database } from '../types/database'

// Valores vindos do .env (raiz do repositório).
const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
const supabaseKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY

// Falha cedo e com mensagem clara se o .env estiver incompleto,
// em vez de dar um erro confuso mais tarde, no meio de uma tela.
if (!supabaseUrl || !supabaseKey) {
  throw new Error(
    'Configuração ausente: defina VITE_SUPABASE_URL e VITE_SUPABASE_PUBLISHABLE_KEY no arquivo .env da raiz do repositório.',
  )
}

// Cliente único do Supabase, usado por todo o site.
// O <Database> liga os tipos gerados: o TypeScript passa a conhecer
// as tabelas, colunas e enums do banco.
export const supabase = createClient<Database>(supabaseUrl, supabaseKey)
