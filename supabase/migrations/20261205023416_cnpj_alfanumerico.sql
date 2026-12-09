-- =====================================================================
-- CNPJ alfanumérico (Receita Federal, a partir de julho/2026)
-- Formato: 12 caracteres [0-9A-Z] + 2 dígitos verificadores numéricos.
-- CNPJs antigos (só números) continuam válidos.
-- O dígito verificador é validado no frontend; aqui garantimos o formato.
-- =====================================================================

-- Um CHECK não pode ser alterado: removemos o antigo e criamos o novo.
-- "institutions_cnpj_check" é o nome que o Postgres deu automaticamente
-- ao check declarado na coluna (padrão tabela_coluna_check).
alter table public.institutions
  drop constraint institutions_cnpj_check;

alter table public.institutions
  add constraint institutions_cnpj_check
  check (cnpj ~ '^[0-9A-Z]{12}[0-9]{2}$');

comment on column public.institutions.cnpj is
  'Sem máscara: 12 caracteres [0-9A-Z] + 2 dígitos verificadores (CNPJ numérico ou alfanumérico). Letras sempre maiúsculas. A máscara é aplicada no frontend.';