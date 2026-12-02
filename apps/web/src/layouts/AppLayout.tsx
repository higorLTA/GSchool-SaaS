import { useState } from 'react'
import { Link, NavLink, Outlet } from 'react-router'
import { useSession } from '../session/useSession'
import { roleLabel } from '../lib/labels'
import { NAV_ITEMS } from './navigation'

// Esqueleto das telas internas: menu lateral + área de conteúdo (<Outlet />).
// Em telas pequenas (celular), o menu vira uma barra com botão ☰.
export function AppLayout() {
  const { fullName, session, memberships, activeMembership, hasRole, signOut } = useSession()
  const [menuOpen, setMenuOpen] = useState(false)

  // Só os itens que o papel da pessoa na escola ativa permite ver.
  const visibleItems = NAV_ITEMS.filter((item) => !item.roles || hasRole(...item.roles))

  return (
    <div className="min-h-screen bg-slate-50 md:flex">
      {/* Barra do topo: só aparece no celular (md:hidden) */}
      <header className="flex items-center justify-between bg-white px-4 py-3 shadow-sm md:hidden">
        <span className="text-lg font-bold text-indigo-600">GSchool</span>
        <button
          aria-label={menuOpen ? 'Fechar menu' : 'Abrir menu'}
          aria-expanded={menuOpen}
          onClick={() => setMenuOpen((open) => !open)}
          className="rounded-lg px-3 py-1 text-xl hover:bg-slate-100"
        >
          ☰
        </button>
      </header>

      {/* Menu lateral: no celular abre/fecha; a partir de "md" fica sempre visível */}
      <aside
        className={`${menuOpen ? 'flex' : 'hidden'} flex-col border-r border-slate-200 bg-white md:flex md:min-h-screen md:w-64`}
      >
        <div className="hidden px-6 pt-6 md:block">
          <span className="text-2xl font-bold text-indigo-600">GSchool</span>
        </div>

        {/* Escola ativa */}
        {activeMembership && (
          <div className="mx-4 mt-4 rounded-lg bg-indigo-50 px-4 py-3">
            <p className="font-medium text-slate-800">{activeMembership.institutionName}</p>
            <p className="text-sm text-slate-500">{activeMembership.roles.map(roleLabel).join(', ')}</p>
            {memberships.length > 1 && (
              <Link to="/escolher-escola" className="mt-1 inline-block text-sm text-indigo-700 underline">
                Trocar de escola
              </Link>
            )}
          </div>
        )}

        {/* Itens do menu */}
        <nav className="mt-4 flex-1 space-y-1 px-4">
          {visibleItems.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end
              onClick={() => setMenuOpen(false)}
              className={({ isActive }) =>
                `block rounded-lg px-4 py-2 ${
                  isActive ? 'bg-indigo-600 font-medium text-white' : 'text-slate-700 hover:bg-slate-100'
                }`
              }
            >
              {item.label}
            </NavLink>
          ))}
        </nav>

        {/* Usuário + sair */}
        <div className="border-t border-slate-200 px-6 py-4">
          <p className="truncate text-sm text-slate-700">{fullName ?? session?.user.email}</p>
          <button
            className="mt-1 text-sm text-slate-500 underline hover:text-slate-700"
            onClick={() => void signOut()}
          >
            Sair
          </button>
        </div>
      </aside>

      {/* Conteúdo da tela atual */}
      <main className="flex-1 p-6 md:p-8">
        <Outlet />
      </main>
    </div>
  )
}
