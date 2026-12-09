-- =====================================================================
-- Pessoas e acadêmico — funções auxiliares
-- Mesmas regras do núcleo: schema "private" (não exposto pela API),
-- security definer com set search_path = '' e schema explícito.
-- =====================================================================

-- ---------------------------------------------------------------------
-- A usuária logada é professora (ativa) desta turma?
-- ---------------------------------------------------------------------
create function private.teaches_class(target_class uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.class_teachers ct
    join public.institution_users iu
      on iu.institution_id = ct.institution_id
     and iu.profile_id = ct.profile_id
    where ct.class_id = target_class
      and ct.profile_id = (select auth.uid())
      and iu.role = 'teacher'
      and iu.active
  );
$$;

comment on function private.teaches_class(uuid) is
  'Verdadeiro se a usuária logada é professora ativa da turma informada. Usado nas policies.';

-- ---------------------------------------------------------------------
-- A usuária logada é professora (ativa) de uma turma onde este aluno
-- tem matrícula ATIVA?
-- ---------------------------------------------------------------------
create function private.teaches_student(target_student uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.enrollments e
    join public.class_teachers ct
      on ct.institution_id = e.institution_id
     and ct.class_id = e.class_id
    join public.institution_users iu
      on iu.institution_id = ct.institution_id
     and iu.profile_id = ct.profile_id
    where e.student_id = target_student
      and e.status = 'active'
      and ct.profile_id = (select auth.uid())
      and iu.role = 'teacher'
      and iu.active
  );
$$;

comment on function private.teaches_student(uuid) is
  'Verdadeiro se a usuária logada é professora ativa de uma turma onde o aluno tem matrícula ativa.';

-- ---------------------------------------------------------------------
-- Validação: só quem é professora ativa da escola entra em class_teachers
-- ---------------------------------------------------------------------
-- A FK garante que o perfil existe; esta função garante que ele é
-- professora (papel teacher, vínculo ativo) NA MESMA escola da turma.
create function private.check_class_teacher()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.institution_users iu
    where iu.institution_id = new.institution_id
      and iu.profile_id = new.profile_id
      and iu.role = 'teacher'
      and iu.active
  ) then
    raise exception 'profile % is not an active teacher of institution %',
      new.profile_id, new.institution_id
      using errcode = '23514', -- check_violation
            hint = 'Vincule a pessoa como professora da escola antes de atribuí-la à turma.';
  end if;
  return new;
end;
$$;

create trigger check_class_teacher
  before insert or update of profile_id, institution_id on public.class_teachers
  for each row execute function private.check_class_teacher();