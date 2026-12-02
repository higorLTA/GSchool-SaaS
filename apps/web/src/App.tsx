import { Navigate, Route, Routes } from 'react-router'
import { LoginPage } from './pages/LoginPage'
import { HomePage } from './pages/HomePage'
import { SelectInstitutionPage } from './pages/SelectInstitutionPage'
import { ComingSoonPage } from './pages/ComingSoonPage'
import { RequireAuth } from './routes/RequireAuth'
import { RequireInstitution } from './routes/RequireInstitution'
import { RequireRole } from './routes/RequireRole'
import { AppLayout } from './layouts/AppLayout'
import { DIRECTOR_ONLY } from './layouts/navigation'

// Mapa de telas do sistema: endereço -> componente.
function App() {
  return (
    <Routes>
      {/* Pública */}
      <Route path="/entrar" element={<LoginPage />} />

      {/* Porta 1: precisa estar logado */}
      <Route element={<RequireAuth />}>
        <Route path="/escolher-escola" element={<SelectInstitutionPage />} />

        {/* Porta 2: precisa ter escolhido uma escola */}
        <Route element={<RequireInstitution />}>
          {/* Layout com menu lateral em volta de todas as telas internas */}
          <Route element={<AppLayout />}>
            <Route path="/" element={<HomePage />} />

            {/* Porta 3: só diretora */}
            <Route element={<RequireRole roles={DIRECTOR_ONLY} />}>
              <Route
                path="/equipe"
                element={
                  <ComingSoonPage title="Equipe" description="Pessoas com acesso à escola e seus papéis." />
                }
              />
              <Route
                path="/auditoria"
                element={
                  <ComingSoonPage title="Auditoria" description="Histórico de alterações feitas na escola." />
                }
              />
            </Route>
          </Route>
        </Route>
      </Route>

      {/* Qualquer endereço desconhecido volta para o início */}
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}

export default App
