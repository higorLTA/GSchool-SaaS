import { useContext } from 'react'
import { SessionContext } from './SessionContext'

// Atalho que as telas usam: const { session, hasRole } = useSession()
export function useSession() {
  const context = useContext(SessionContext)
  if (!context) {
    throw new Error('useSession() precisa ser usado dentro de <SessionProvider>.')
  }
  return context
}
