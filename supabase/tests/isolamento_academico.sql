-- =====================================================================
-- Testes de isolamento — pessoas e acadêmico (Tópico 3)
-- Rodar no SQL Editor do gschool-dev DEPOIS do seed.sql.
-- Tudo roda dentro de begin/rollback: nada fica gravado.
-- Resultado esperado: a última linha mostra "TODOS OS TESTES PASSARAM".
-- Se algum falhar, aparece um erro começando com "FALHOU".
--
-- Testa escola × escola E papel × papel:
--   diretora A, professora A, financeiro A, professora B, anônimo
--   e secretaria.ab (secretária na A, auxiliar na B) — se existir.
-- =====================================================================

begin;

-- Guarda os ids (como admin, antes de simular login)
select
  set_config('test.dir_a',  (select id::text from auth.users where email = 'diretora.a@teste.dev'),    true),
  set_config('test.prof_a', (select id::text from auth.users where email = 'professora.a@teste.dev'),  true),
  set_config('test.prof_b', (select id::text from auth.users where email = 'professora.b@teste.dev'),  true),
  set_config('test.fin_a',  (select id::text from auth.users where email = 'financeiro.a@teste.dev'),  true),
  set_config('test.sec_ab', coalesce((select id::text from auth.users where email = 'secretaria.ab@teste.dev'), ''), true),
  set_config('test.esc_a', 'aaaaaaaa-0000-4000-8000-000000000001', true),
  set_config('test.esc_b', 'bbbbbbbb-0000-4000-8000-000000000002', true);

do $$
begin
  -- set_config com valor nulo grava texto vazio (''), por isso o nullif
  if nullif(current_setting('test.dir_a', true), '') is null then
    raise exception 'FALHOU: usuário diretora.a@teste.dev não encontrado.';
  end if;
  if nullif(current_setting('test.prof_a', true), '') is null then
    raise exception 'FALHOU: usuário professora.a@teste.dev não encontrado.';
  end if;
  if nullif(current_setting('test.prof_b', true), '') is null then
    raise exception 'FALHOU: usuário professora.b@teste.dev não encontrado.';
  end if;
  if nullif(current_setting('test.fin_a', true), '') is null then
    raise exception 'FALHOU: usuário financeiro.a@teste.dev não encontrado. Crie em Authentication → Add user e rode o seed.sql de novo.';
  end if;
  if not exists (
    select 1 from public.institution_users
    where profile_id = current_setting('test.fin_a')::uuid and role = 'finance' and active
  ) then
    raise exception 'FALHOU: financeiro.a@teste.dev existe, mas sem vínculo de financeiro. Rode o seed.sql de novo.';
  end if;
  if not exists (select 1 from public.students where id = 'a5000000-0000-4000-8000-000000000001') then
    raise exception 'FALHOU: dados do Tópico 3 não encontrados. Rode o seed.sql antes.';
  end if;
end $$;

-- =====================================================================
-- Como DIRETORA A — vê tudo da A, nada da B
-- =====================================================================
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.dir_a'), 'role', 'authenticated')::text, true);

do $$
declare n int;
begin
  select count(*) into n from public.students;       if n <> 4 then raise exception 'FALHOU 10.1: diretora A vê % alunos (esperado 4)', n; end if;
  select count(*) into n from public.student_health; if n <> 2 then raise exception 'FALHOU 10.1: diretora A vê % fichas de saúde (esperado 2)', n; end if;
  select count(*) into n from public.guardians;      if n <> 5 then raise exception 'FALHOU 10.1: diretora A vê % responsáveis (esperado 5)', n; end if;
  select count(*) into n from public.enrollments;    if n <> 5 then raise exception 'FALHOU 10.1: diretora A vê % matrículas (esperado 5)', n; end if;
  select count(*) into n from public.classes;        if n <> 3 then raise exception 'FALHOU 10.1: diretora A vê % turmas (esperado 3)', n; end if;

  -- 10.2 não cria aluno na escola B
  begin
    insert into public.students (institution_id, full_name, birth_date)
    values (current_setting('test.esc_b')::uuid, 'Intruso', '2023-01-01');
    raise exception 'FALHOU 10.2: diretora A criou aluno na escola B';
  exception when insufficient_privilege then null;
  end;

  -- 10.3 trava de escola: não matricula aluno da A em turma da B
  begin
    insert into public.enrollments (institution_id, student_id, class_id, status)
    values (current_setting('test.esc_a')::uuid,
            'a5000000-0000-4000-8000-000000000003',   -- Carla (A)
            'bc000000-0000-4000-8000-000000000001',   -- Berçário B
            'pending');
    raise exception 'FALHOU 10.3: aluno da escola A matriculado em turma da escola B';
  exception when foreign_key_violation then null;
  end;

  -- 10.4 no máximo 1 matrícula ativa por aluno
  begin
    insert into public.enrollments (institution_id, student_id, class_id)
    values (current_setting('test.esc_a')::uuid,
            'a5000000-0000-4000-8000-000000000002',   -- Bruno (já ativo)
            'ac000000-0000-4000-8000-000000000002');
    raise exception 'FALHOU 10.4: aluno ficou com 2 matrículas ativas';
  exception when unique_violation then null;
  end;

  -- 10.5 aluno com matrícula não pode ser apagado (saída = status)
  begin
    delete from public.students where id = 'a5000000-0000-4000-8000-000000000002';
    raise exception 'FALHOU 10.5: aluno com matrícula foi apagado';
  exception when foreign_key_violation then null;
  end;

  -- 10.6 só professora ativa da escola entra em class_teachers
  begin
    insert into public.class_teachers (institution_id, class_id, profile_id)
    values (current_setting('test.esc_a')::uuid,
            'ac000000-0000-4000-8000-000000000002',
            current_setting('test.fin_a')::uuid);
    raise exception 'FALHOU 10.6: financeiro foi escalado como professora';
  exception when check_violation then null;
  end;

  -- 10.7 (parte 1) diretora A cadastra aluno na própria escola → funciona
  insert into public.students (institution_id, full_name, birth_date)
  values (current_setting('test.esc_a')::uuid, 'Aluno Teste Auditoria', '2023-01-01');

  raise notice 'OK: testes da diretora A';
end $$;

reset role;

-- =====================================================================
-- Como PROFESSORA A — só alunos com matrícula ATIVA na turma dela
-- (Ana e Bruno; não vê Carla, de outra turma, nem Davi, transferido)
-- =====================================================================
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.prof_a'), 'role', 'authenticated')::text, true);

do $$
declare n int;
begin
  select count(*) into n from public.students;
  if n <> 2 then raise exception 'FALHOU 10.8: professora A vê % alunos (esperado 2)', n; end if;

  select count(*) into n from public.students
   where id in ('a5000000-0000-4000-8000-000000000003', 'a5000000-0000-4000-8000-000000000004');
  if n <> 0 then raise exception 'FALHOU 10.8: professora A vê Carla (outra turma) ou Davi (transferido)'; end if;

  select count(*) into n from public.student_health;
  if n <> 1 then raise exception 'FALHOU 10.9: professora A vê % fichas de saúde (esperado 1, a da Ana)', n; end if;

  select count(*) into n from public.enrollments;
  if n <> 2 then raise exception 'FALHOU 10.8: professora A vê % matrículas (esperado 2)', n; end if;

  select count(*) into n from public.guardians;
  if n <> 0 then raise exception 'FALHOU 10.10: professora A vê responsáveis'; end if;

  select count(*) into n from public.student_guardians;
  if n <> 0 then raise exception 'FALHOU 10.10: professora A vê vínculos de responsáveis'; end if;

  select count(*) into n from public.classes;
  if n <> 3 then raise exception 'FALHOU 10.11: professora A vê % turmas (esperado 3, todas da A)', n; end if;

  -- 10.12 não cadastra aluno
  begin
    insert into public.students (institution_id, full_name, birth_date)
    values (current_setting('test.esc_a')::uuid, 'Intruso', '2023-01-01');
    raise exception 'FALHOU 10.12: professora A cadastrou aluno';
  exception when insufficient_privilege then null;
  end;

  -- 10.12 não altera aluno (update silenciosamente afeta 0 linhas)
  update public.students set full_name = 'Alterado'
   where id = 'a5000000-0000-4000-8000-000000000001';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FALHOU 10.12: professora A alterou aluno'; end if;

  raise notice 'OK: testes da professora A';
end $$;

reset role;

-- 10.13 professora A desativada na escola perde o acesso na hora
update public.institution_users set active = false
 where profile_id = current_setting('test.prof_a')::uuid
   and institution_id = current_setting('test.esc_a')::uuid;

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.prof_a'), 'role', 'authenticated')::text, true);

do $$
declare n int;
begin
  select count(*) into n from public.students;
  if n <> 0 then raise exception 'FALHOU 10.13: professora A desativada ainda vê % alunos', n; end if;
  raise notice 'OK: professora desativada perde acesso';
end $$;

reset role;

-- =====================================================================
-- Como FINANCEIRO A — vê cadastro e matrículas, NÃO vê saúde
-- =====================================================================
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.fin_a'), 'role', 'authenticated')::text, true);

do $$
declare n int;
begin
  select count(*) into n from public.students;       if n <> 5 then raise exception 'FALHOU 10.14: financeiro A vê % alunos (esperado 5, incluindo o criado no 10.7)', n; end if;
  select count(*) into n from public.guardians;      if n <> 5 then raise exception 'FALHOU 10.14: financeiro A vê % responsáveis (esperado 5)', n; end if;
  select count(*) into n from public.enrollments;    if n <> 5 then raise exception 'FALHOU 10.14: financeiro A vê % matrículas (esperado 5)', n; end if;
  select count(*) into n from public.student_health; if n <> 0 then raise exception 'FALHOU 10.15: financeiro A vê fichas de saúde'; end if;

  begin
    insert into public.students (institution_id, full_name, birth_date)
    values (current_setting('test.esc_a')::uuid, 'Intruso', '2023-01-01');
    raise exception 'FALHOU 10.16: financeiro A cadastrou aluno';
  exception when insufficient_privilege then null;
  end;

  raise notice 'OK: testes do financeiro A';
end $$;

reset role;

-- =====================================================================
-- Como PROFESSORA B — só a turma dela na B, nada da A
-- =====================================================================
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('test.prof_b'), 'role', 'authenticated')::text, true);

do $$
declare n int;
begin
  select count(*) into n from public.students;
  if n <> 2 then raise exception 'FALHOU 10.17: professora B vê % alunos (esperado 2)', n; end if;

  select count(*) into n from public.students where institution_id = current_setting('test.esc_a')::uuid;
  if n <> 0 then raise exception 'FALHOU 10.17: professora B vê alunos da escola A'; end if;

  select count(*) into n from public.classes where institution_id = current_setting('test.esc_a')::uuid;
  if n <> 0 then raise exception 'FALHOU 10.17: professora B vê turmas da escola A'; end if;

  raise notice 'OK: testes da professora B';
end $$;

reset role;

-- =====================================================================
-- Como SECRETARIA.AB — papéis diferentes em escolas diferentes
-- (secretária na A: vê tudo da A; auxiliar na B: só a turma dela)
-- =====================================================================
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', nullif(current_setting('test.sec_ab'), ''), 'role', 'authenticated')::text, true);

do $$
declare n int;
begin
  if current_setting('test.sec_ab') = '' then
    raise notice 'PULADO: secretaria.ab@teste.dev não existe neste banco';
    return;
  end if;

  -- 4 da A (+1 criado no 10.7) como secretária + 2 da B como auxiliar
  select count(*) into n from public.students;
  if n <> 7 then raise exception 'FALHOU 10.18: secretaria.ab vê % alunos (esperado 7)', n; end if;

  -- saúde: 2 da A + 1 da B (Eva)
  select count(*) into n from public.student_health;
  if n <> 3 then raise exception 'FALHOU 10.18: secretaria.ab vê % fichas de saúde (esperado 3)', n; end if;

  -- responsáveis: só os da A (na B ela é professora)
  select count(*) into n from public.guardians where institution_id = current_setting('test.esc_b')::uuid;
  if n <> 0 then raise exception 'FALHOU 10.18: secretaria.ab vê responsáveis da escola B'; end if;

  -- secretária não apaga aluno (0 linhas)
  delete from public.students where id = 'a5000000-0000-4000-8000-000000000003';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FALHOU 10.19: secretária apagou aluno'; end if;

  raise notice 'OK: testes da secretaria.ab';
end $$;

reset role;

-- =====================================================================
-- Como ANÔNIMO — sem nenhum acesso (permissão revogada)
-- =====================================================================
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);

do $$
declare n int;
begin
  begin
    select count(*) into n from public.students;
    raise exception 'FALHOU 10.20: anon leu students';
  exception when insufficient_privilege then null;
  end;
  begin
    select count(*) into n from public.student_health;
    raise exception 'FALHOU 10.20: anon leu student_health';
  exception when insufficient_privilege then null;
  end;
  raise notice 'OK: testes do anônimo';
end $$;

reset role;

-- =====================================================================
-- 10.7 (parte 2) o aluno criado pela diretora A gerou auditoria
-- =====================================================================
do $$
declare n int;
begin
  select count(*) into n from public.audit_logs
   where entity = 'students'
     and action = 'INSERT'
     and actor_id = current_setting('test.dir_a')::uuid
     and after ->> 'full_name' = 'Aluno Teste Auditoria';
  if n <> 1 then raise exception 'FALHOU 10.7: auditoria do novo aluno não encontrada'; end if;
end $$;

rollback;

select 'TODOS OS TESTES PASSARAM' as resultado;
