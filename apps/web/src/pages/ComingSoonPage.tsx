// Tela provisória para seções que ainda serão construídas.
export function ComingSoonPage({ title, description }: { title: string; description: string }) {
  return (
    <div>
      <h1 className="text-2xl font-bold text-slate-800">{title}</h1>
      <p className="mt-2 text-slate-600">{description}</p>
      <p className="mt-6 inline-block rounded-lg bg-amber-50 px-4 py-2 text-sm text-amber-800">
        Em construção: esta seção chega nos próximos tópicos.
      </p>
    </div>
  )
}
