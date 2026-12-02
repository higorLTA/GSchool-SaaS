import { useEffect, useState } from 'react'
import { supabase } from '../lib/supabase'
import { useSession } from '../session/useSession'
import { translateError } from '../lib/errors'
import { formatCnpj } from '../lib/format'
import { institutionStatusLabel, roleLabel, type InstitutionStatus } from '../lib/labels'
import type { Database } from '../types/database'

type InstitutionRow = Pick<
  Database['public']['Tables']['institutions']['Row'],
  'id' | 'name' | 'cnpj' | 'city' | 'state' | 'status'
>

export function HomePage() {
  const { fullName, session, activeMembership } = useSession()
  const [institutions, setInstitutions] = useState<InstitutionRow[] | null>(null)
  const [error, setError] = useState<string | null>(null)

  // Pergunta ao banco: "quais escolas existem?" — SEM filtro no código.
  // Quem filtra é o RLS: cada pessoa recebe só as escolas em que tem vínculo.
  useEffect(() => {
    let cancelled = false

    supabase
      .from('institutions')
      .select('id, name, cnpj, city, state, status')
      .order('name')
      .then(({ data, error: queryError }) => {
        if (cancelled) return
        if (queryError) setError(translateError(queryError))
        else setInstitutions(data)
      })

    return () => {
      cancelled = true
    }
  }, [])

  if (!activeMembership) return null // a guarda garante que existe

  const current = institutions?.find((institution) => institution.id === activeMembership.institutionId)

  return (
    <div className="space-y-6">
      <h1 className="text-2xl font-bold text-slate-800">Olá, {fullName ?? session?.user.email}!</h1>

      {error && (
        <p role="alert" className="rounded-lg bg-red-50 px-4 py-2 text-red-700">
          {error}
        </p>
      )}

      {/* Escola atual */}
      <section className="rounded-xl bg-white p-6 shadow-sm">
        <h2 className="text-sm font-semibold tracking-wide text-slate-500 uppercase">Escola atual</h2>
        {!current ? (
          <p className="mt-2 text-slate-500">{institutions ? 'Escola não encontrada.' : 'Carregando...'}</p>
        ) : (
          <dl className="mt-3 grid gap-3 sm:grid-cols-2">
            <div>
              <dt className="text-sm text-slate-500">Nome</dt>
              <dd className="font-medium text-slate-800">{current.name}</dd>
            </div>
            <div>
              <dt className="text-sm text-slate-500">CNPJ</dt>
              <dd className="font-medium text-slate-800">{formatCnpj(current.cnpj)}</dd>
            </div>
            <div>
              <dt className="text-sm text-slate-500">Cidade</dt>
              <dd className="font-medium text-slate-800">
                {current.city ? `${current.city}${current.state ? ` / ${current.state}` : ''}` : '—'}
              </dd>
            </div>
            <div>
              <dt className="text-sm text-slate-500">Situação</dt>
              <dd className="font-medium text-slate-800">
                {institutionStatusLabel(current.status as InstitutionStatus)}
              </dd>
            </div>
            <div>
              <dt className="text-sm text-slate-500">Seu papel</dt>
              <dd className="font-medium text-slate-800">{activeMembership.roles.map(roleLabel).join(', ')}</dd>
            </div>
          </dl>
        )}
      </section>

      {/* Prova do isolamento (temporário: sai quando o painel do diretor chegar, no Tópico 11) */}
      <section className="rounded-xl border border-dashed border-indigo-300 bg-indigo-50 p-6">
        <h2 className="text-sm font-semibold tracking-wide text-indigo-700 uppercase">Verificação de isolamento</h2>
        <p className="mt-2 text-slate-700">
          Escolas que o banco liberou para você: <b>{institutions?.length ?? '...'}</b>
        </p>
        <ul className="mt-2 list-inside list-disc text-slate-700">
          {institutions?.map((institution) => (
            <li key={institution.id}>{institution.name}</li>
          ))}
        </ul>
        <p className="mt-3 text-xs text-slate-500">
          A consulta não tem filtro no código. Quem decide o que aparece aqui é o RLS do banco.
        </p>
      </section>
    </div>
  )
}
