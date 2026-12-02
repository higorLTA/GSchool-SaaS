import { Link } from 'react-router'

// Aparece dentro do layout quando a pessoa abre uma tela que o papel dela não permite.
export function ForbiddenPage() {
  return (
    <div className="mx-auto max-w-md rounded-xl bg-white p-8 text-center shadow-sm">
      <h1 className="text-xl font-bold text-slate-800">Acesso não permitido</h1>
      <p className="mt-2 text-slate-600">Você não tem permissão para acessar esta página.</p>
      <Link to="/" className="mt-4 inline-block text-indigo-700 underline">
        Voltar ao início
      </Link>
    </div>
  )
}
