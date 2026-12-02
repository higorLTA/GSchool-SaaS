# Frontend — fundação (Tópico 2)

Base da aplicação web: login, escolha de escola, menu por papel e a ligação com o banco.
Nenhuma tela de negócio ainda (alunos, financeiro): elas são construídas sobre esta base.

## Stack

| Peça | Papel |
|---|---|
| React 19 + TypeScript | componentes de tela, com tipos verificados |
| Vite 8 | servidor de desenvolvimento e build |
| Tailwind CSS v4 | estilo por classes utilitárias (`@tailwindcss/vite`) |
| React Router v7 | navegação entre telas (pacote `react-router`) |
| `@supabase/supabase-js` | login (Supabase Auth) e consultas ao banco |
| Oxlint | linter |

## Como rodar

Ver [apps/web/README.md](../../apps/web/README.md).

O `.env` fica **na raiz do repositório** (um só para o projeto todo). O `vite.config.ts`
aponta para ele com `envDir: '../..'`. Só variáveis com prefixo `VITE_` chegam ao navegador.

| Variável | O que é |
|---|---|
| `VITE_SUPABASE_URL` | URL do projeto Supabase (`https://<ref>.supabase.co`) |
| `VITE_SUPABASE_PUBLISHABLE_KEY` | chave publishable (`sb_publishable_...`). Pode ficar no navegador: quem protege os dados é o RLS |

A chave **secret** nunca entra no frontend.

### Scripts (`apps/web`)

| Comando | O que faz |
|---|---|
| `npm run dev` | servidor local em http://localhost:5173 com hot reload |
| `npm run build` | confere os tipos (`tsc -b`) e gera a versão de produção em `dist/` |
| `npm run lint` | aponta código suspeito (Oxlint) |
| `npm run preview` | serve o `dist/` localmente |
| `npm run gen:types` | gera `src/types/database.ts` a partir do banco `gschool-dev` |

Rode `npm run gen:types` sempre que uma migration nova for aplicada.

## Estrutura de pastas

```
apps/web/src/
├── components/   peças reutilizáveis (FullPageLoading, ErrorScreen)
├── layouts/      AppLayout (menu lateral) e navigation.ts (itens do menu)
├── lib/          supabase.ts, labels.ts, format.ts, errors.ts
├── pages/        uma tela por arquivo
├── routes/       guardas de rota (RequireAuth, RequireInstitution, RequireRole)
├── session/      sessão do usuário (SessionContext, SessionProvider, useSession)
└── types/        database.ts (gerado — não editar à mão)
```

## Rotas e guardas

| Endereço | Tela | Guardas |
|---|---|---|
| `/entrar` | Login | nenhuma (quem já está logado é redirecionado para `/`) |
| `/escolher-escola` | Escolha de escola | logado |
| `/` | Painel inicial | logado + escola ativa |
| `/equipe` | Equipe (em construção) | logado + escola ativa + diretora |
| `/auditoria` | Auditoria (em construção) | logado + escola ativa + diretora |
| qualquer outro | redireciona para `/` | — |

Endereços em português (são vistos pelo usuário); componentes em inglês.

As guardas são componentes que envolvem grupos de rotas e usam `<Outlet />`:

1. **`RequireAuth`**: sem sessão → `/entrar`. Erro ao carregar os vínculos → tela de erro.
2. **`RequireInstitution`**: sem vínculos → "Acesso ainda não liberado". Sem escola ativa → `/escolher-escola`.
3. **`RequireRole`**: papel não permitido na escola ativa → "Acesso não permitido".

## Sessão do usuário (`src/session/`)

O `SessionProvider` envolve o site inteiro e qualquer tela lê os dados com `useSession()`:

- `session`: sessão do Supabase Auth (`null` = ninguém logado). O `supabase-js` guarda o login no navegador.
- `fullName`: `profiles.full_name`.
- `memberships`: escolas com vínculo **ativo**, com a lista de papéis em cada uma.
  A consulta filtra `profile_id = usuário logado`, porque a policy de `institution_users` deixa
  um membro ver os vínculos de **toda** a escola.
- `activeMembership`: escola escolhida. Fica lembrada em `localStorage` (`gschool.activeInstitutionId`);
  só é aceita se estiver entre os vínculos do usuário. Quem tem um vínculo só já entra com ele escolhido.
- `hasRole(...papéis)`: decide **o que mostrar**. Não é proteção.

## Interface em PT-BR

Regra do projeto: código em inglês, tudo o que o usuário vê em português.

| Arquivo | Conteúdo |
|---|---|
| `lib/labels.ts` | tradução de papéis e status (`Record<...>` obriga a traduzir todos os valores) |
| `lib/format.ts` | CNPJ (numérico e alfanumérico, com validação de DV), telefone, datas no fuso `America/Sao_Paulo`, R$ |
| `lib/errors.ts` | `translateError()`: erros do banco e do login em mensagens amigáveis (ex.: `42501` → "Você não tem permissão para esta ação.") |

O banco guarda valores sem formatação; a máscara é aplicada só na tela.
Datas sem hora (`date`) não passam por conversão de fuso, para não "voltarem" um dia.

## Segurança: o que o frontend faz e o que não faz

| Camada | Função | É segurança? |
|---|---|---|
| Menu filtrado por papel | não mostra o link | não (usabilidade) |
| Guardas de rota | bloqueiam a tela se o endereço for digitado | não (usabilidade) |
| RLS no Postgres | o banco só devolve o que a pessoa pode ver | **sim** |

Consequência prática: consultas ao banco **não precisam** de filtro de escola para garantir segurança
(o RLS já filtra), mas **devem** filtrar por `institution_id` da escola ativa para mostrar só a escola
em que a pessoa está trabalhando.

## Como adicionar uma tela nova

1. Criar o componente em `src/pages/`.
2. Adicionar a rota em `src/App.tsx`, dentro da guarda adequada.
3. Se a tela tiver item no menu, adicionar uma linha em `src/layouts/navigation.ts`
   (com `roles` se for restrita).

## Roteiro de testes manuais

Usuários de teste (somente `gschool-dev`): `diretora.a`, `professora.a`, `diretora.b`, `professora.b`
e `secretaria.ab` (Secretária na A, Professora na B), todos `@teste.dev`.

- **Login**: deslogado vai para `/entrar`; senha errada mostra mensagem; F5 mantém o login; "Sair" volta para `/entrar`.
- **Escola**: quem tem 1 vínculo entra direto; `secretaria.ab` escolhe entre A e B; a escolha sobrevive ao F5.
- **Menu**: diretoras veem Início, Equipe e Auditoria; os demais só Início; `/equipe` digitado por professora mostra "Acesso não permitido".
- **Isolamento**: no painel, cada diretora e professora vê **1** escola (a sua); `secretaria.ab` vê 2.
- **Adulteração**: trocar `gschool.activeInstitutionId` no Local Storage pelo id de outra escola não muda a escola ativa.
- **Rede**: na aba Network, a resposta de `institutions` só contém as escolas permitidas (o filtro é feito no banco).
- **Celular**: abaixo de 768 px o menu vira barra com botão ☰.

## Pendências

- **CNPJ alfanumérico**: desde julho/2026 a Receita emite CNPJ com letras nos 12 primeiros caracteres.
  O frontend já aceita os dois formatos; o `check` de `institutions.cnpj` (só dígitos) precisa ser
  ajustado numa migration nova (previsto para o Tópico 3).
- Telas reais de Equipe e Auditoria.
- "Esqueci minha senha".
- No deploy (Tópico 12): configurar o servidor para devolver `index.html` em qualquer endereço (SPA).
