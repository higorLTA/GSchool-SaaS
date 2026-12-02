import { useNavigate } from 'react-router'
import { useSession } from '../session/useSession'
import { institutionStatusLabel, roleLabel } from '../lib/labels'
import { NoAccessPage } from './NoAccessPage'

// Lista as escolas em que o usuário tem vínculo para ele escolher uma.
export function SelectInstitutionPage() {
  const { fullName, memberships, activeMembership, selectInstitution, signOut } = useSession()
  const navigate = useNavigate()

  if (memberships.length === 0) {
    return <NoAccessPage />
  }

  function choose(institutionId: string) {
    selectInstitution(institutionId)
    navigate('/', { replace: true })
  }

  return (
    <main className="flex min-h-screen items-center justify-center bg-slate-50 px-4">
      <div className="w-full max-w-md rounded-xl bg-white p-8 shadow-md">
        <h1 className="text-xl font-bold text-slate-800">Olá{fullName ? `, ${fullName}` : ''}!</h1>
        <p className="mt-1 text-slate-600">Em qual escola você quer trabalhar agora?</p>

        <ul className="mt-6 space-y-3">
          {memberships.map((membership) => {
            const isActive = membership.institutionId === activeMembership?.institutionId
            return (
              <li key={membership.institutionId}>
                <button
                  onClick={() => choose(membership.institutionId)}
                  className={`w-full rounded-lg border px-4 py-3 text-left hover:border-indigo-400 hover:bg-indigo-50 ${
                    isActive ? 'border-indigo-500 bg-indigo-50' : 'border-slate-200'
                  }`}
                >
                  <span className="flex items-center justify-between">
                    <span className="font-medium text-slate-800">{membership.institutionName}</span>
                    {membership.institutionStatus !== 'active' && (
                      <span className="rounded-full bg-amber-100 px-2 py-0.5 text-xs text-amber-800">
                        {institutionStatusLabel(membership.institutionStatus)}
                      </span>
                    )}
                  </span>
                  <span className="mt-1 block text-sm text-slate-500">
                    {membership.roles.map(roleLabel).join(', ')}
                    {isActive && ' · escola atual'}
                  </span>
                </button>
              </li>
            )
          })}
        </ul>

        <button
          className="mt-6 text-sm text-slate-500 underline hover:text-slate-700"
          onClick={() => void signOut()}
        >
          Sair
        </button>
      </div>
    </main>
  )
}
