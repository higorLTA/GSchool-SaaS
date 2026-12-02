import { createContext } from 'react'
import type { Session } from '@supabase/supabase-js'
import type { AppRole, InstitutionStatus } from '../lib/labels'

// Um vínculo do usuário com UMA escola (com todos os papéis que ele tem nela).
export type Membership = {
  institutionId: string
  institutionName: string
  institutionStatus: InstitutionStatus
  roles: AppRole[]
}

// Tudo o que as telas podem ler/usar através de useSession().
export type SessionContextValue = {
  session: Session | null // null = ninguém logado
  fullName: string | null // nome do perfil (profiles.full_name)
  memberships: Membership[] // escolas em que o usuário tem vínculo ativo
  activeMembership: Membership | null // escola escolhida agora (null = ainda não escolheu)
  loading: boolean // true enquanto ainda estamos descobrindo tudo isso
  error: string | null // erro ao carregar os dados (já em PT-BR)
  signIn: (email: string, password: string) => Promise<string | null> // devolve a mensagem de erro, ou null se deu certo
  signOut: () => Promise<void>
  selectInstitution: (institutionId: string | null) => void
  hasRole: (...roles: AppRole[]) => boolean // só para decidir o que MOSTRAR; quem protege é o RLS
}

// Começa como null: se alguém usar useSession() fora do Provider, avisamos.
export const SessionContext = createContext<SessionContextValue | null>(null)
