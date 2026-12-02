import type { AppRole } from '../lib/labels'

// Grupos de papéis reutilizados no menu E nas rotas (uma fonte só da verdade).
export const DIRECTOR_ONLY: AppRole[] = ['director']

export type NavItem = {
  to: string // endereço da tela
  label: string // texto no menu (PT-BR)
  roles?: AppRole[] // quem vê; sem "roles" = todos da escola veem
}

// Itens do menu lateral, na ordem em que aparecem.
// Para uma tela nova: adicione uma linha aqui e a rota no App.tsx.
export const NAV_ITEMS: NavItem[] = [
  { to: '/', label: 'Início' },
  { to: '/equipe', label: 'Equipe', roles: DIRECTOR_ONLY },
  { to: '/auditoria', label: 'Auditoria', roles: DIRECTOR_ONLY },
]
