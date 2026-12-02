# GSchool — Web

Aplicação web do GSchool (React + TypeScript + Vite + Tailwind + Supabase).

## Rodar localmente

Pré-requisito: Node.js 22 ou superior (o projeto usa o 24 LTS).

1. Na **raiz do repositório**, copie `.env.example` para `.env` e preencha
   `VITE_SUPABASE_URL` e `VITE_SUPABASE_PUBLISHABLE_KEY` (projeto `gschool-dev`).
2. Nesta pasta (`apps/web`):

   ```bash
   npm install
   npm run dev
   ```

3. Abra http://localhost:5173

Documentação completa: [docs/frontend/fundacao.md](../../docs/frontend/fundacao.md).
