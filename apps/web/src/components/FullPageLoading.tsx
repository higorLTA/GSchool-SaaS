// Tela de "Carregando..." ocupando a página toda.
// Usada enquanto descobrimos se há alguém logado.
export function FullPageLoading() {
  return (
    <div className="flex min-h-screen items-center justify-center bg-slate-50">
      <p className="text-slate-500" role="status">
        Carregando...
      </p>
    </div>
  )
}
