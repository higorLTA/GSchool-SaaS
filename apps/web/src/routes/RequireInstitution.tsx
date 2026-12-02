import { Navigate, Outlet } from 'react-router'
import { useSession } from '../session/useSession'
import { NoAccessPage } from '../pages/NoAccessPage'

// Guarda de rota: só deixa passar quem já tem uma escola ativa.
// Fica DENTRO do RequireAuth, então aqui já sabemos que há alguém logado.
export function RequireInstitution() {
  const { memberships, activeMembership } = useSession()

  if (memberships.length === 0) {
    return <NoAccessPage />
  }

  if (!activeMembership) {
    return <Navigate to="/escolher-escola" replace />
  }

  return <Outlet />
}
