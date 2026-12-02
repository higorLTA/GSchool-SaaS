import { useSession } from '../session/useSession'

// Mostrada para quem tem login, mas nenhum vínculo ativo com escola.
export function NoAccessPage() {
  const { session, signOut } = useSession()

  return (
    <main className="flex min-h-screen items-center justify-center bg-slate-50 px-4">
      <div className="w-full max-w-md space-y-4 rounded-xl bg-white p-8 text-center shadow-md">
        <h1 className="text-xl font-bold text-slate-800">Acesso ainda não liberado</h1>
        <p className="text-slate-600">
          O login <b>{session?.user.email}</b> ainda não está ligado a nenhuma escola. Peça à direção da escola para
          liberar o seu acesso.
        </p>
        <button
          className="rounded-lg bg-slate-200 px-4 py-2 text-slate-800 hover:bg-slate-300"
          onClick={() => void signOut()}
        >
          Sair
        </button>
      </div>
    </main>
  )
}
