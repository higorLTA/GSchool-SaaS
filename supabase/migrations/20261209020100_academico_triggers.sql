-- =====================================================================
-- Pessoas e acadêmico — triggers de updated_at e auditoria
-- Reaproveita as funções do núcleo:
--   private.set_updated_at()   → atualiza updated_at antes de cada UPDATE
--   private.audit_row_change() → grava antes/depois em audit_logs
-- =====================================================================

-- ---------------------------------------------------------------------
-- updated_at automático
-- (class_teachers não tem updated_at: a linha só é criada ou apagada)
-- ---------------------------------------------------------------------
create trigger set_updated_at
  before update on public.students
  for each row execute function private.set_updated_at();

create trigger set_updated_at
  before update on public.student_health
  for each row execute function private.set_updated_at();

create trigger set_updated_at
  before update on public.guardians
  for each row execute function private.set_updated_at();

create trigger set_updated_at
  before update on public.student_guardians
  for each row execute function private.set_updated_at();

create trigger set_updated_at
  before update on public.classes
  for each row execute function private.set_updated_at();

create trigger set_updated_at
  before update on public.enrollments
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------
-- Auditoria: quem criou, alterou ou apagou o quê, e quando
-- (audit_logs só é visível para a diretora da escola)
-- ---------------------------------------------------------------------
create trigger audit_row_change
  after insert or update or delete on public.students
  for each row execute function private.audit_row_change();

create trigger audit_row_change
  after insert or update or delete on public.student_health
  for each row execute function private.audit_row_change();

create trigger audit_row_change
  after insert or update or delete on public.guardians
  for each row execute function private.audit_row_change();

create trigger audit_row_change
  after insert or update or delete on public.student_guardians
  for each row execute function private.audit_row_change();

create trigger audit_row_change
  after insert or update or delete on public.classes
  for each row execute function private.audit_row_change();

create trigger audit_row_change
  after insert or update or delete on public.class_teachers
  for each row execute function private.audit_row_change();

create trigger audit_row_change
  after insert or update or delete on public.enrollments
  for each row execute function private.audit_row_change();
