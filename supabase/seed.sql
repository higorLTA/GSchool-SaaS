-- =====================================================================
-- Dados fictícios para o ambiente de DESENVOLVIMENTO (gschool-dev).
-- NUNCA executar em produção.
--
-- Pré-requisito: criar no painel (Authentication → Add user) os usuários:
--   diretora.a@teste.dev, professora.a@teste.dev  (Escola A)
--   diretora.b@teste.dev, professora.b@teste.dev  (Escola B)
--
-- Pode ser executado mais de uma vez sem duplicar nada.
-- =====================================================================

-- Garante um profile para cada usuário (cobre usuários criados antes
-- do trigger handle_new_user existir)
insert into public.profiles (id, full_name)
select u.id, u.raw_user_meta_data ->> 'full_name'
from auth.users u
on conflict (id) do nothing;

-- Escolas (CNPJs fictícios, gerados com dígitos verificadores válidos)
insert into public.institutions (id, name, cnpj, city, state)
values
  ('aaaaaaaa-0000-4000-8000-000000000001', 'Escola Fictícia A', '11222333000181', 'São Paulo', 'SP'),
  ('bbbbbbbb-0000-4000-8000-000000000002', 'Escola Fictícia B', '44555666000181', 'Campinas',  'SP')
on conflict (id) do nothing;

-- Vínculos (busca o id de cada usuário pelo e-mail)
insert into public.institution_users (institution_id, profile_id, role)
select v.institution_id::uuid, u.id, v.role::public.app_role
from (
  values
    ('aaaaaaaa-0000-4000-8000-000000000001', 'diretora.a@teste.dev',   'director'),
    ('aaaaaaaa-0000-4000-8000-000000000001', 'professora.a@teste.dev', 'teacher'),
    ('bbbbbbbb-0000-4000-8000-000000000002', 'diretora.b@teste.dev',   'director'),
    ('bbbbbbbb-0000-4000-8000-000000000002', 'professora.b@teste.dev', 'teacher')
) as v (institution_id, email, role)
join auth.users u on u.email = v.email
on conflict (institution_id, profile_id, role) do nothing;

-- Conferência: deve listar 4 vínculos
select i.name as escola, u.email, iu.role
from public.institution_users iu
join public.institutions i on i.id = iu.institution_id
join auth.users u on u.id = iu.profile_id
order by i.name, iu.role;

-- ------------------------------------------------------------
-- Usuária com vínculo em DUAS escolas (testa a tela de escolha).
-- Pré-requisito: criar antes no painel (Authentication → Add user,
-- marcar "Auto Confirm User") o usuário secretaria.ab@teste.dev.
-- Somente gschool-dev.
-- ------------------------------------------------------------
update public.profiles
set full_name = 'Sara Multiescola'
where id = (select id from auth.users where email = 'secretaria.ab@teste.dev');

insert into public.institution_users (institution_id, profile_id, role)
select i.id, u.id, v.role::public.app_role
from (values
  ('Escola Fictícia A', 'secretary'),
  ('Escola Fictícia B', 'teacher')
) as v(school_name, role)
join public.institutions i on i.name = v.school_name
join auth.users u on u.email = 'secretaria.ab@teste.dev'
on conflict (institution_id, profile_id, role) do nothing;

-- =====================================================================
-- Tópico 3 — Pessoas e acadêmico (dados fictícios, SÓ gschool-dev)
--
-- Pré-requisito extra: criar no painel (Authentication → Add user,
-- marcar "Auto Confirm User") o usuário financeiro.a@teste.dev.
--
-- Cenário montado para os testes do passo 10:
--   Escola A
--     Maternal II A (2026)  → professora.a (regente)
--         Ana   (ativa)   — alergia a amendoim; mãe (financeira) e avó buscam
--         Bruno (ativo)
--         Davi  (transferido em jun/2026) → professora NÃO deve ver
--     Pré I B (2026)        → sem professora
--         Carla (ativa)   — intolerância à lactose
--     Pré I A (2027)        → rematrícula: Ana com matrícula "pending"
--   Escola B
--     Berçário B (2026)     → professora.b (regente) + secretaria.ab (auxiliar)
--         Eva, Felipe (ativos)
--
-- IDs fixos (padrão: 1º bloco = escola + tipo) para o seed poder rodar
-- de novo sem duplicar (on conflict do nothing):
--   ac…/bc… = turmas (classes)      a5…/b5… = alunos (students)
--   a6…/b6… = responsáveis (guardians) ae…/be… = matrículas (enrollments)
-- =====================================================================

-- Financeiro da Escola A
insert into public.institution_users (institution_id, profile_id, role)
select 'aaaaaaaa-0000-4000-8000-000000000001', u.id, 'finance'
from auth.users u
where u.email = 'financeiro.a@teste.dev'
on conflict (institution_id, profile_id, role) do nothing;

-- ---------------------------------------------------------------------
-- Turmas
-- ---------------------------------------------------------------------
insert into public.classes (id, institution_id, name, school_year, stage, shift, capacity)
values
  ('ac000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'Maternal II A', 2026, 'daycare',   'morning',   15),
  ('ac000000-0000-4000-8000-000000000002', 'aaaaaaaa-0000-4000-8000-000000000001', 'Pré I B',       2026, 'preschool', 'afternoon', 20),
  ('ac000000-0000-4000-8000-000000000003', 'aaaaaaaa-0000-4000-8000-000000000001', 'Pré I A',       2027, 'preschool', 'morning',   20),
  ('bc000000-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000002', 'Berçário B',    2026, 'daycare',   'full_time', 10)
on conflict (id) do nothing;

-- Professoras das turmas (busca o id pelo e-mail)
insert into public.class_teachers (institution_id, class_id, profile_id, teaching_role)
select v.institution_id::uuid, v.class_id::uuid, u.id, v.teaching_role
from (
  values
    ('aaaaaaaa-0000-4000-8000-000000000001', 'ac000000-0000-4000-8000-000000000001', 'professora.a@teste.dev',  'lead'),
    ('bbbbbbbb-0000-4000-8000-000000000002', 'bc000000-0000-4000-8000-000000000001', 'professora.b@teste.dev',  'lead'),
    ('bbbbbbbb-0000-4000-8000-000000000002', 'bc000000-0000-4000-8000-000000000001', 'secretaria.ab@teste.dev', 'assistant')
) as v (institution_id, class_id, email, teaching_role)
join auth.users u on u.email = v.email
on conflict do nothing;

-- ---------------------------------------------------------------------
-- Alunos e fichas de saúde
-- ---------------------------------------------------------------------
insert into public.students (id, institution_id, full_name, preferred_name, birth_date)
values
  ('a5000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'Ana Beatriz Souza',  'Aninha', '2023-03-14'),
  ('a5000000-0000-4000-8000-000000000002', 'aaaaaaaa-0000-4000-8000-000000000001', 'Bruno Lima Costa',   null,     '2023-07-02'),
  ('a5000000-0000-4000-8000-000000000003', 'aaaaaaaa-0000-4000-8000-000000000001', 'Carla Mendes Rocha', 'Carlinha','2022-05-20'),
  ('a5000000-0000-4000-8000-000000000004', 'aaaaaaaa-0000-4000-8000-000000000001', 'Davi Alves Pereira', null,     '2023-01-09'),
  ('b5000000-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000002', 'Eva Martins Dias',   null,     '2025-02-11'),
  ('b5000000-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000002', 'Felipe Ramos Silva', 'Lipe',   '2025-04-27')
on conflict (id) do nothing;

insert into public.student_health (institution_id, student_id, allergies, dietary_restrictions, medical_notes)
values
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'Amendoim (grave)', 'Sem amendoim e derivados', 'Possui receita de antialérgico na secretaria.'),
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000003', null, 'Intolerância à lactose', null),
  ('bbbbbbbb-0000-4000-8000-000000000002', 'b5000000-0000-4000-8000-000000000001', 'Dipirona', null, null)
on conflict do nothing;

-- ---------------------------------------------------------------------
-- Responsáveis e vínculos
-- ---------------------------------------------------------------------
insert into public.guardians (id, institution_id, full_name, phone, email)
values
  ('a6000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'Mariana Souza',   '5511987650001', 'mariana.souza@teste.dev'),
  ('a6000000-0000-4000-8000-000000000002', 'aaaaaaaa-0000-4000-8000-000000000001', 'Helena Souza',    '5511987650002', null),
  ('a6000000-0000-4000-8000-000000000003', 'aaaaaaaa-0000-4000-8000-000000000001', 'Ricardo Costa',   '5511987650003', 'ricardo.costa@teste.dev'),
  ('a6000000-0000-4000-8000-000000000004', 'aaaaaaaa-0000-4000-8000-000000000001', 'Patrícia Rocha',  '5511987650004', null),
  ('a6000000-0000-4000-8000-000000000005', 'aaaaaaaa-0000-4000-8000-000000000001', 'Juliana Pereira', '5511987650005', null),
  ('b6000000-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000002', 'Gustavo Dias',    '5519987650001', null),
  ('b6000000-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000002', 'Lívia Ramos',     '5519987650002', 'livia.ramos@teste.dev')
on conflict (id) do nothing;

insert into public.student_guardians
  (institution_id, student_id, guardian_id, relationship, is_financial_responsible, can_pick_up)
values
  -- Ana: mãe paga e busca; avó só busca
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'a6000000-0000-4000-8000-000000000001', 'mother',      true,  true),
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'a6000000-0000-4000-8000-000000000002', 'grandparent', false, true),
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000002', 'a6000000-0000-4000-8000-000000000003', 'father',      true,  true),
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000003', 'a6000000-0000-4000-8000-000000000004', 'mother',      true,  true),
  ('aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000004', 'a6000000-0000-4000-8000-000000000005', 'mother',      true,  true),
  ('bbbbbbbb-0000-4000-8000-000000000002', 'b5000000-0000-4000-8000-000000000001', 'b6000000-0000-4000-8000-000000000001', 'father',      true,  true),
  ('bbbbbbbb-0000-4000-8000-000000000002', 'b5000000-0000-4000-8000-000000000002', 'b6000000-0000-4000-8000-000000000002', 'mother',      true,  true)
on conflict do nothing;

-- ---------------------------------------------------------------------
-- Matrículas
-- ---------------------------------------------------------------------
insert into public.enrollments (id, institution_id, student_id, class_id, status, start_date, end_date)
values
  ('ae000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'ac000000-0000-4000-8000-000000000001', 'active',      '2026-02-02', null),
  ('ae000000-0000-4000-8000-000000000002', 'aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000002', 'ac000000-0000-4000-8000-000000000001', 'active',      '2026-02-02', null),
  ('ae000000-0000-4000-8000-000000000003', 'aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000003', 'ac000000-0000-4000-8000-000000000002', 'active',      '2026-02-02', null),
  ('ae000000-0000-4000-8000-000000000004', 'aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000004', 'ac000000-0000-4000-8000-000000000001', 'transferred', '2026-02-02', '2026-06-30'),
  ('ae000000-0000-4000-8000-000000000005', 'aaaaaaaa-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'ac000000-0000-4000-8000-000000000003', 'pending',     '2027-02-01', null),
  ('be000000-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000002', 'b5000000-0000-4000-8000-000000000001', 'bc000000-0000-4000-8000-000000000001', 'active',      '2026-02-02', null),
  ('be000000-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000002', 'b5000000-0000-4000-8000-000000000002', 'bc000000-0000-4000-8000-000000000001', 'active',      '2026-02-02', null)
on conflict do nothing;

-- ---------------------------------------------------------------------
-- Conferência: quantidade por escola
-- Esperado: Escola A → 3 turmas, 4 alunos, 5 responsáveis, 5 matrículas
--           Escola B → 1 turma,  2 alunos, 2 responsáveis, 2 matrículas
-- ---------------------------------------------------------------------
select
  i.name as escola,
  (select count(*) from public.classes     c where c.institution_id = i.id) as turmas,
  (select count(*) from public.students    s where s.institution_id = i.id) as alunos,
  (select count(*) from public.guardians   g where g.institution_id = i.id) as responsaveis,
  (select count(*) from public.enrollments e where e.institution_id = i.id) as matriculas,
  (select count(*) from public.class_teachers ct where ct.institution_id = i.id) as professoras_em_turmas
from public.institutions i
order by i.name;