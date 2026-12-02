import { useEffect, useState, type ReactNode } from 'react'
import type { Session } from '@supabase/supabase-js'
import { supabase } from '../lib/supabase'
import { translateError } from '../lib/errors'
import type { AppRole, InstitutionStatus } from '../lib/labels'
import { SessionContext, type Membership } from './SessionContext'

// Chave usada para lembrar a escola escolhida entre um acesso e outro.
const ACTIVE_INSTITUTION_KEY = 'gschool.activeInstitutionId'

function readStoredInstitution(): string | null {
  try {
    return localStorage.getItem(ACTIVE_INSTITUTION_KEY)
  } catch {
    return null // navegador bloqueou o armazenamento: só não lembramos a escolha
  }
}

function storeInstitution(institutionId: string | null) {
  try {
    if (institutionId) localStorage.setItem(ACTIVE_INSTITUTION_KEY, institutionId)
    else localStorage.removeItem(ACTIVE_INSTITUTION_KEY)
  } catch {
    // idem: sem armazenamento, segue funcionando sem lembrar
  }
}

// Busca o nome do perfil e os vínculos ATIVOS do usuário, em paralelo.
async function loadUserData(userId: string) {
  const [profileResult, linksResult] = await Promise.all([
    supabase.from('profiles').select('full_name').eq('id', userId).single(),
    supabase
      .from('institution_users')
      // "institutions ( ... )" traz junto os dados da escola, seguindo a foreign key.
      .select('role, institutions ( id, name, status )')
      // O RLS deixa ver os vínculos de TODA a escola; aqui queremos só os meus.
      .eq('profile_id', userId)
      .eq('active', true),
  ])

  if (profileResult.error) throw profileResult.error
  if (linksResult.error) throw linksResult.error

  // Agrupa por escola: a mesma pessoa pode ter mais de um papel na mesma escola.
  const byInstitution = new Map<string, Membership>()
  for (const link of linksResult.data) {
    const institution = link.institutions
    if (!institution) continue

    const existing = byInstitution.get(institution.id)
    if (existing) {
      existing.roles.push(link.role)
    } else {
      byInstitution.set(institution.id, {
        institutionId: institution.id,
        institutionName: institution.name,
        institutionStatus: institution.status as InstitutionStatus,
        roles: [link.role],
      })
    }
  }

  const memberships = [...byInstitution.values()].sort((a, b) =>
    a.institutionName.localeCompare(b.institutionName, 'pt-BR'),
  )

  return { fullName: profileResult.data.full_name, memberships }
}

export function SessionProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null)
  const [authLoading, setAuthLoading] = useState(true)
  const [loadedUserId, setLoadedUserId] = useState<string | null>(null)
  const [fullName, setFullName] = useState<string | null>(null)
  const [memberships, setMemberships] = useState<Membership[]>([])
  const [activeInstitutionId, setActiveInstitutionId] = useState<string | null>(readStoredInstitution)
  const [error, setError] = useState<string | null>(null)

  // 1) Descobre se já existe sessão salva e passa a "escutar" login/logout.
  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      setSession(data.session)
      setAuthLoading(false)
    })

    const { data: listener } = supabase.auth.onAuthStateChange((_event, newSession) => {
      // Aqui só guardamos a sessão. Consultas ao banco ficam no efeito abaixo
      // (a documentação do Supabase recomenda não chamar o banco dentro deste callback).
      setSession(newSession)
    })

    // Ao desmontar, para de escutar (evita "vazamento" de memória).
    return () => listener.subscription.unsubscribe()
  }, [])

  const userId = session?.user.id ?? null

  // 2) Sempre que o usuário logado mudar, carrega perfil e vínculos dele.
  useEffect(() => {
    if (!userId) {
      setFullName(null)
      setMemberships([])
      setError(null)
      return
    }

    let cancelled = false // se o usuário mudar no meio da busca, ignoramos a resposta velha

    loadUserData(userId)
      .then((result) => {
        if (cancelled) return
        setFullName(result.fullName)
        setMemberships(result.memberships)
        setError(null)
        // Mantém a escola lembrada se ela ainda for válida;
        // se o usuário só tem uma escola, já escolhe ela;
        // senão, deixa sem escolha (a tela de escolha vai aparecer).
        setActiveInstitutionId((current) => {
          if (current && result.memberships.some((m) => m.institutionId === current)) return current
          return result.memberships.length === 1 ? result.memberships[0].institutionId : null
        })
      })
      .catch((err: unknown) => {
        if (!cancelled) setError(translateError(err))
      })
      .finally(() => {
        if (!cancelled) setLoadedUserId(userId)
      })

    return () => {
      cancelled = true
    }
  }, [userId])

  // 3) Lembra a escola escolhida no navegador.
  useEffect(() => {
    storeInstitution(activeInstitutionId)
  }, [activeInstitutionId])

  // "Carregando" = ainda checando a sessão OU logado mas sem os vínculos desse usuário.
  const loading = authLoading || (userId !== null && loadedUserId !== userId)

  const activeMembership = memberships.find((m) => m.institutionId === activeInstitutionId) ?? null

  async function signIn(email: string, password: string): Promise<string | null> {
    const { error: signInError } = await supabase.auth.signInWithPassword({
      email: email.trim(),
      password,
    })
    return signInError ? translateError(signInError) : null
  }

  async function signOut() {
    await supabase.auth.signOut()
    setActiveInstitutionId(null)
  }

  function selectInstitution(institutionId: string | null) {
    // Só aceita escolas em que o usuário realmente tem vínculo.
    if (institutionId && !memberships.some((m) => m.institutionId === institutionId)) return
    setActiveInstitutionId(institutionId)
  }

  function hasRole(...roles: AppRole[]): boolean {
    return activeMembership?.roles.some((role) => roles.includes(role)) ?? false
  }

  return (
    <SessionContext.Provider
      value={{
        session,
        fullName,
        memberships,
        activeMembership,
        loading,
        error,
        signIn,
        signOut,
        selectInstitution,
        hasRole,
      }}
    >
      {children}
    </SessionContext.Provider>
  )
}
