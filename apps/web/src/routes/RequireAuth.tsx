import { Navigate, Outlet, useLocation } from 'react-router'
import { useSession } from '../session/useSession'
import { FullPageLoading } from '../components/FullPageLoading'
import { ErrorScreen } from '../components/ErrorScreen'

// Guarda de rota: só deixa passar quem está logado.
// Quem não está logado vai para /entrar, e guardamos de onde veio
// para voltar para lá depois do login.
export function RequireAuth() {
  const { session, loading, error } = useSession()
  const location = useLocation()

  if (loading) {
    return <FullPageLoading />
  }

  if (!session) {
    return <Navigate to="/entrar" replace state={{ from: location.pathname }} />
  }

  // Logado, mas falhou ao carregar perfil/vínculos (ex.: sem internet).
  // Sem isso, a falha pareceria "você não tem nenhuma escola".
  if (error) {
    return <ErrorScreen message={error} />
  }

  // Logado e com dados carregados: mostra a rota "de dentro".
  return <Outlet />
}
