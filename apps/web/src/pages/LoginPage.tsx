import { useState } from 'react'
import { Navigate, useLocation } from 'react-router'
import { useSession } from '../session/useSession'
import { FullPageLoading } from '../components/FullPageLoading'

export function LoginPage() {
  const { session, loading, signIn } = useSession()
  const location = useLocation()

  // "Inputs controlados": o React guarda o valor de cada campo no estado.
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [submitting, setSubmitting] = useState(false)

  // Para onde ir depois do login: a página que a pessoa tentou abrir, ou o painel.
  const from = (location.state as { from?: string } | null)?.from ?? '/'

  // Já está logado? Não faz sentido ver o login: segue em frente.
  if (session) {
    return <Navigate to={from} replace />
  }

  // Ainda descobrindo se há sessão salva: evita "piscar" o formulário.
  if (loading) {
    return <FullPageLoading />
  }

  async function handleSubmit() {
    setError(null)
    setSubmitting(true)
    const message = await signIn(email, password)
    if (message) {
      setError(message)
      setSubmitting(false)
    }
    // Se deu certo, não precisamos fazer nada: o SessionProvider recebe a
    // nova sessão, esta tela é redesenhada e o <Navigate> acima redireciona.
  }

  return (
    <main className="flex min-h-screen items-center justify-center bg-slate-50 px-4">
      <div className="w-full max-w-sm rounded-xl bg-white p-8 shadow-md">
        <h1 className="text-center text-3xl font-bold text-indigo-600">GSchool</h1>
        <p className="mt-1 text-center text-sm text-slate-500">Gestão escolar</p>

        <form
          className="mt-8 space-y-4"
          onSubmit={(event) => {
            event.preventDefault() // impede o navegador de recarregar a página
            void handleSubmit()
          }}
        >
          <div>
            <label htmlFor="email" className="block text-sm font-medium text-slate-700">
              E-mail
            </label>
            <input
              id="email"
              type="email"
              autoComplete="email"
              required
              value={email}
              onChange={(event) => setEmail(event.target.value)}
              className="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 focus:border-indigo-500 focus:ring-2 focus:ring-indigo-200 focus:outline-none"
            />
          </div>

          <div>
            <label htmlFor="password" className="block text-sm font-medium text-slate-700">
              Senha
            </label>
            <input
              id="password"
              type="password"
              autoComplete="current-password"
              required
              value={password}
              onChange={(event) => setPassword(event.target.value)}
              className="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 focus:border-indigo-500 focus:ring-2 focus:ring-indigo-200 focus:outline-none"
            />
          </div>

          {error && (
            <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">
              {error}
            </p>
          )}

          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-lg bg-indigo-600 px-4 py-2 font-medium text-white hover:bg-indigo-700 disabled:cursor-not-allowed disabled:opacity-60"
          >
            {submitting ? 'Entrando...' : 'Entrar'}
          </button>
        </form>
      </div>
    </main>
  )
}
