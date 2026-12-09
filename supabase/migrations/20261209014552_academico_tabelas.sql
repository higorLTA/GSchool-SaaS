-- =====================================================================
-- Pessoas e acadêmico — tabelas
-- Tabelas: students, student_health, guardians, student_guardians,
--          classes, class_teachers, enrollments
-- RLS é ativado aqui mesmo (tabela nasce fechada); as policies vêm na
-- migration academico_rls. Triggers (updated_at/auditoria) vêm depois.
--
-- Padrão de "trava de escola" (FK composta):
--   as tabelas-pai têm unique (institution_id, id), e as tabelas-filhas
--   apontam para (institution_id, x_id). Assim o banco garante que
--   aluno, responsável, turma e matrícula são SEMPRE da mesma escola.
-- =====================================================================

-- ---------------------------------------------------------------------
-- students — alunos
-- ---------------------------------------------------------------------
create table public.students (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions (id) on delete cascade,
  full_name       text not null check (btrim(full_name) <> ''),
  preferred_name  text,
  birth_date      date not null,
  cpf             text check (cpf ~ '^[0-9]{11}$'),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  -- alvo das FKs compostas (também serve de índice por escola)
  unique (institution_id, id),
  -- o mesmo CPF não se repete na mesma escola (vários nulos são permitidos)
  unique (institution_id, cpf)
);

comment on table public.students is
  'Alunos da escola. Dados de menores (LGPD art. 14): só o mínimo necessário.';
comment on column public.students.preferred_name is
  'Como a criança é chamada na turma (apelido ou nome social).';
comment on column public.students.cpf is
  'Opcional. Somente dígitos (11). A máscara é aplicada no frontend.';

alter table public.students enable row level security;

-- ---------------------------------------------------------------------
-- student_health — saúde do aluno (dado sensível, LGPD art. 11)
-- Tabela separada para ter regras de acesso mais rígidas que students.
-- ---------------------------------------------------------------------
create table public.student_health (
  id                    uuid primary key default gen_random_uuid(),
  institution_id        uuid not null references public.institutions (id) on delete cascade,
  student_id            uuid not null,
  allergies             text,
  dietary_restrictions  text,
  medical_notes         text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  -- 1 para 1: cada aluno tem no máximo uma ficha de saúde
  unique (institution_id, student_id),
  foreign key (institution_id, student_id)
    references public.students (institution_id, id) on delete cascade
);

comment on table public.student_health is
  'Ficha de saúde do aluno (1 para 1). Dado sensível: o Financeiro não tem acesso.';

alter table public.student_health enable row level security;

-- ---------------------------------------------------------------------
-- guardians — responsáveis (cadastro por escola)
-- ---------------------------------------------------------------------
create table public.guardians (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions (id) on delete cascade,
  profile_id      uuid references public.profiles (id) on delete set null,
  full_name       text not null check (btrim(full_name) <> ''),
  cpf             text check (cpf ~ '^[0-9]{11}$'),
  phone           text check (phone ~ '^55[0-9]{10,11}$'),
  email           text check (email ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (institution_id, id),
  unique (institution_id, cpf),
  unique (institution_id, profile_id)
);

-- Usado no futuro portal dos pais: "quais registros de responsável são meus?"
create index guardians_profile_id_idx on public.guardians (profile_id);

comment on table public.guardians is
  'Responsáveis pelos alunos. Mesmo pai em duas escolas = dois registros (isolamento).';
comment on column public.guardians.profile_id is
  'Login do responsável (portal dos pais, futuro). Vazio enquanto não tiver acesso.';
comment on column public.guardians.phone is
  'Somente dígitos com DDI 55 + DDD + número (formato WhatsApp).';

alter table public.guardians enable row level security;

-- ---------------------------------------------------------------------
-- student_guardians — quem é responsável por quem
-- ---------------------------------------------------------------------
create table public.student_guardians (
  id                        uuid primary key default gen_random_uuid(),
  institution_id            uuid not null references public.institutions (id) on delete cascade,
  student_id                uuid not null,
  guardian_id               uuid not null,
  relationship              text not null
                              check (relationship in ('mother', 'father', 'grandparent',
                                                      'uncle_aunt', 'stepparent',
                                                      'legal_guardian', 'other')),
  is_financial_responsible  boolean not null default false,
  can_pick_up               boolean not null default false,
  created_at                timestamptz not null default now(),
  updated_at                timestamptz not null default now(),
  -- o mesmo par aluno × responsável não se repete
  -- (começa por institution_id para servir de índice da FK de students)
  unique (institution_id, student_id, guardian_id),
  foreign key (institution_id, student_id)
    references public.students (institution_id, id) on delete cascade,
  foreign key (institution_id, guardian_id)
    references public.guardians (institution_id, id) on delete cascade
);

-- índice da FK de guardians (o Postgres NÃO cria índice de FK sozinho)
create index student_guardians_guardian_idx
  on public.student_guardians (institution_id, guardian_id);

-- No máximo UM responsável financeiro por aluno (índice único parcial)
create unique index student_guardians_one_financial_idx
  on public.student_guardians (student_id)
  where is_financial_responsible;

comment on table public.student_guardians is
  'Vínculo aluno × responsável: parentesco, quem paga e quem pode buscar.';
comment on column public.student_guardians.can_pick_up is
  'Autorizado a buscar a criança. Padrão false: a autorização precisa ser explícita.';

alter table public.student_guardians enable row level security;

-- ---------------------------------------------------------------------
-- classes — turmas
-- ---------------------------------------------------------------------
create table public.classes (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions (id) on delete cascade,
  name            text not null check (btrim(name) <> ''),
  school_year     smallint not null check (school_year between 2000 and 2100),
  stage           text not null
                    check (stage in ('daycare', 'preschool', 'elementary_early',
                                     'elementary_late', 'high_school')),
  shift           text not null
                    check (shift in ('morning', 'afternoon', 'full_time', 'evening')),
  capacity        smallint check (capacity > 0),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (institution_id, id),
  -- não pode haver duas "Maternal II A" no mesmo ano da mesma escola
  unique (institution_id, school_year, name)
);

comment on table public.classes is
  'Turmas por ano letivo.';
comment on column public.classes.stage is
  'daycare = creche/berçário; preschool = pré-escola; elementary_early = fundamental I; elementary_late = fundamental II; high_school = ensino médio.';
comment on column public.classes.capacity is
  'Número de vagas (opcional). Usado na matrícula e rematrícula.';

alter table public.classes enable row level security;

-- ---------------------------------------------------------------------
-- class_teachers — professoras de cada turma
-- ---------------------------------------------------------------------
create table public.class_teachers (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions (id) on delete cascade,
  class_id        uuid not null,
  profile_id      uuid not null references public.profiles (id) on delete cascade,
  teaching_role   text not null default 'lead'
                    check (teaching_role in ('lead', 'assistant')),
  created_at      timestamptz not null default now(),
  unique (institution_id, class_id, profile_id),
  foreign key (institution_id, class_id)
    references public.classes (institution_id, id) on delete cascade
);

-- Usado em toda verificação "de quais turmas esta professora é?"
create index class_teachers_profile_id_idx on public.class_teachers (profile_id);

comment on table public.class_teachers is
  'Professoras de cada turma. lead = regente; assistant = auxiliar.';

alter table public.class_teachers enable row level security;

-- ---------------------------------------------------------------------
-- enrollments — matrículas
-- ---------------------------------------------------------------------
create table public.enrollments (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions (id) on delete cascade,
  student_id      uuid not null,
  class_id        uuid not null,
  status          text not null default 'active'
                    check (status in ('pending', 'active', 'completed',
                                      'transferred', 'canceled')),
  -- "hoje" no horário de Brasília (o servidor roda em UTC)
  start_date      date not null default (now() at time zone 'America/Sao_Paulo')::date,
  end_date        date,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  -- checks com nome: a mensagem de erro fica legível (e o frontend
  -- pode traduzir cada uma para PT-BR)
  constraint enrollments_end_after_start_check
    check (end_date is null or end_date >= start_date),
  -- matrícula encerrada precisa da data de saída
  constraint enrollments_end_date_required_check
    check (status in ('pending', 'active') or end_date is not null),
  -- Sem "on delete": o padrão (NO ACTION) impede apagar aluno ou turma
  -- que tenha matrícula. A saída do aluno se registra pelo status.
  foreign key (institution_id, student_id)
    references public.students (institution_id, id),
  foreign key (institution_id, class_id)
    references public.classes (institution_id, id)
);

-- índices das duas FKs (e das buscas "matrículas do aluno"/"alunos da turma")
create index enrollments_student_idx on public.enrollments (institution_id, student_id);
create index enrollments_class_idx   on public.enrollments (institution_id, class_id);

-- No máximo UMA matrícula ativa por aluno
create unique index enrollments_one_active_per_student_idx
  on public.enrollments (student_id)
  where status = 'active';

comment on table public.enrollments is
  'Matrículas. Aluno nunca é apagado ao sair: a matrícula muda de status.';
comment on column public.enrollments.status is
  'pending = reservada (pré-matrícula/rematrícula); active = cursando; completed = concluiu; transferred = saiu para outra escola; canceled = desistência.';

alter table public.enrollments enable row level security;
