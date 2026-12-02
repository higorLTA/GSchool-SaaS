import { Outlet } from 'react-router'
import { useSession } from '../session/useSession'
import type { AppRole } from '../lib/labels'
import { ForbiddenPage } from '../pages/ForbiddenPage'

// Guarda de rota: só mostra a tela para quem tem um dos papéis na escola ativa.
// Isso é conforto de navegação; quem protege os DADOS é o RLS no banco.
export function RequireRole({ roles }: { roles: AppRole[] }) {
  const { hasRole } = useSession()

  if (!hasRole(...roles)) {
    return <ForbiddenPage />
  }

  return <Outlet />
}
