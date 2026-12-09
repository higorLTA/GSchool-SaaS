-- =====================================================================
-- Pessoas e acadêmico — políticas de acesso (RLS)
-- O RLS já foi ativado na migration academico_tabelas (tabelas fechadas).
-- Aqui abrimos só o necessário, por papel, conforme a matriz do Tópico 3.
--
-- Regra: nas tabelas novas usamos has_role com os papéis da EQUIPE,
-- nunca is_member. Assim, quando os responsáveis (guardian) ganharem
-- login, eles não enxergam a escola inteira.
-- Uma policy por ação (select/insert/update/delete): quando mais de um
-- papel pode a mesma coisa, as condições ficam juntas com "or".
-- =====================================================================

-- ---------------------------------------------------------------------
-- students
-- ---------------------------------------------------------------------
-- Ver: diretora, secretária, financeiro; professora só dos alunos
-- com matrícula ativa nas turmas dela.
create policy "students_select"
  on public.students for select
  to authenticated
  using (
    private.has_role(institution_id, '{director,secretary,finance}')
    or private.teaches_student(id)
  );

create policy "students_insert"
  on public.students for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "students_update"
  on public.students for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

-- Apagar é só para corrigir cadastro errado; saída de aluno = status da matrícula.
create policy "students_delete"
  on public.students for delete
  to authenticated
  using (private.has_role(institution_id, '{director}'));

-- ---------------------------------------------------------------------
-- student_health (dado sensível: financeiro NÃO vê)
-- ---------------------------------------------------------------------
create policy "student_health_select"
  on public.student_health for select
  to authenticated
  using (
    private.has_role(institution_id, '{director,secretary}')
    or private.teaches_student(student_id)
  );

create policy "student_health_insert"
  on public.student_health for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "student_health_update"
  on public.student_health for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "student_health_delete"
  on public.student_health for delete
  to authenticated
  using (private.has_role(institution_id, '{director}'));

-- ---------------------------------------------------------------------
-- guardians (professora não vê: CPF/telefone dos pais ficam protegidos)
-- ---------------------------------------------------------------------
create policy "guardians_select"
  on public.guardians for select
  to authenticated
  using (private.has_role(institution_id, '{director,secretary,finance}'));

create policy "guardians_insert"
  on public.guardians for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "guardians_update"
  on public.guardians for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "guardians_delete"
  on public.guardians for delete
  to authenticated
  using (private.has_role(institution_id, '{director}'));

-- ---------------------------------------------------------------------
-- student_guardians (secretária também pode apagar: corrigir vínculo)
-- ---------------------------------------------------------------------
create policy "student_guardians_select"
  on public.student_guardians for select
  to authenticated
  using (private.has_role(institution_id, '{director,secretary,finance}'));

create policy "student_guardians_insert"
  on public.student_guardians for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "student_guardians_update"
  on public.student_guardians for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "student_guardians_delete"
  on public.student_guardians for delete
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'));

-- ---------------------------------------------------------------------
-- classes (toda a equipe vê as turmas da escola)
-- ---------------------------------------------------------------------
create policy "classes_select"
  on public.classes for select
  to authenticated
  using (private.has_role(institution_id, '{director,secretary,teacher,finance}'));

create policy "classes_insert"
  on public.classes for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "classes_update"
  on public.classes for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "classes_delete"
  on public.classes for delete
  to authenticated
  using (private.has_role(institution_id, '{director}'));

-- ---------------------------------------------------------------------
-- class_teachers (toda a equipe vê quem leciona em cada turma)
-- ---------------------------------------------------------------------
create policy "class_teachers_select"
  on public.class_teachers for select
  to authenticated
  using (private.has_role(institution_id, '{director,secretary,teacher,finance}'));

create policy "class_teachers_insert"
  on public.class_teachers for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "class_teachers_update"
  on public.class_teachers for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "class_teachers_delete"
  on public.class_teachers for delete
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'));

-- ---------------------------------------------------------------------
-- enrollments (professora vê só as matrículas ativas das turmas dela)
-- ---------------------------------------------------------------------
create policy "enrollments_select"
  on public.enrollments for select
  to authenticated
  using (
    private.has_role(institution_id, '{director,secretary,finance}')
    or (status = 'active' and private.teaches_class(class_id))
  );

create policy "enrollments_insert"
  on public.enrollments for insert
  to authenticated
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "enrollments_update"
  on public.enrollments for update
  to authenticated
  using (private.has_role(institution_id, '{director,secretary}'))
  with check (private.has_role(institution_id, '{director,secretary}'));

create policy "enrollments_delete"
  on public.enrollments for delete
  to authenticated
  using (private.has_role(institution_id, '{director}'));

-- ---------------------------------------------------------------------
-- Defesa em camadas: permissões das tabelas
-- ---------------------------------------------------------------------
-- O Supabase dá, por padrão, todas as permissões das tabelas novas para
-- anon e authenticated, e quem filtra é o RLS. Aqui tiramos o que
-- nenhum dos dois deveria ter mesmo que uma policy fosse criada por engano:
--   * anon (não logado) não tem nada a fazer nestas tabelas;
--   * TRUNCATE (esvaziar a tabela inteira) NÃO passa pelo RLS.
revoke all on
  public.students, public.student_health, public.guardians,
  public.student_guardians, public.classes, public.class_teachers,
  public.enrollments
from anon;

revoke truncate on
  public.students, public.student_health, public.guardians,
  public.student_guardians, public.classes, public.class_teachers,
  public.enrollments
from authenticated;
