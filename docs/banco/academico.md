# Banco de dados — Pessoas e acadêmico

Guarda o coração da escola: alunos, ficha de saúde, responsáveis, turmas, professoras de cada turma e matrículas. Segue o mesmo padrão do núcleo (`institution_id` + RLS + policies + auditoria + testes), com uma novidade: o acesso depende da **escola** e também do **papel**. A professora vê só os alunos das turmas dela; a secretaria vê todos.

Como são dados de crianças, a LGPD exige cuidado extra (art. 14: melhor interesse da criança; art. 11: dado sensível de saúde). Por isso a coleta é mínima, a saúde fica numa tabela separada com acesso mais restrito e toda alteração é auditada.

Migrations:
- `*_cnpj_alfanumerico.sql` — `institutions.cnpj` aceita o CNPJ alfanumérico da Receita (jul/2026)
- `*_academico_tabelas.sql` — tabelas (RLS ativado na criação)
- `*_academico_funcoes.sql` — funções auxiliares e validação de professora
- `*_academico_rls.sql` — policies por papel + revogação de permissões
- `*_academico_triggers.sql` — `updated_at` e auditoria

Testes: `supabase/tests/isolamento_academico.sql`.

## Diagrama

```mermaid
erDiagram
    INSTITUTIONS ||--o{ STUDENTS : "tem"
    STUDENTS ||--o| STUDENT_HEALTH : "ficha de saúde (1 para 1)"
    STUDENTS ||--o{ STUDENT_GUARDIANS : "tem"
    GUARDIANS ||--o{ STUDENT_GUARDIANS : "responde por"
    PROFILES |o--o{ GUARDIANS : "login futuro (portal dos pais)"
    STUDENTS ||--o{ ENROLLMENTS : "matriculado em"
    CLASSES ||--o{ ENROLLMENTS : "recebe"
    CLASSES ||--o{ CLASS_TEACHERS : "tem"
    PROFILES ||--o{ CLASS_TEACHERS : "leciona"

    STUDENTS {
        uuid id PK
        uuid institution_id FK
        text full_name
        text preferred_name "apelido / nome social"
        date birth_date
        text cpf "opcional, 11 dígitos"
    }
    STUDENT_HEALTH {
        uuid id PK
        uuid institution_id FK
        uuid student_id FK "único"
        text allergies
        text dietary_restrictions
        text medical_notes
    }
    GUARDIANS {
        uuid id PK
        uuid institution_id FK
        uuid profile_id FK "opcional"
        text full_name
        text cpf "opcional"
        text phone "55 + DDD + número"
        text email
    }
    STUDENT_GUARDIANS {
        uuid id PK
        uuid institution_id FK
        uuid student_id FK
        uuid guardian_id FK
        text relationship
        boolean is_financial_responsible "máx. 1 por aluno"
        boolean can_pick_up "padrão false"
    }
    CLASSES {
        uuid id PK
        uuid institution_id FK
        text name
        smallint school_year
        text stage
        text shift
        smallint capacity "vagas, opcional"
    }
    CLASS_TEACHERS {
        uuid id PK
        uuid institution_id FK
        uuid class_id FK
        uuid profile_id FK
        text teaching_role "lead | assistant"
    }
    ENROLLMENTS {
        uuid id PK
        uuid institution_id FK
        uuid student_id FK
        uuid class_id FK
        text status
        date start_date
        date end_date
    }
```

## Tabelas

| Tabela | Para que serve |
|---|---|
| `students` | Alunos. Só o mínimo: nome, nome de tratamento, nascimento e CPF opcional. |
| `student_health` | Alergias, restrições alimentares e observações médicas (1 por aluno). Separada para o Financeiro não ter acesso. |
| `guardians` | Responsáveis, cadastrados **por escola** (o mesmo pai em duas escolas = dois registros). `profile_id` fica vazio até existir o portal dos pais. |
| `student_guardians` | Quem é responsável por quem: parentesco, quem paga (`is_financial_responsible`, no máximo 1 por aluno) e quem pode buscar (`can_pick_up`, autorização explícita). |
| `classes` | Turmas por ano letivo (`school_year`), com etapa, turno e número de vagas. |
| `class_teachers` | Professoras de cada turma: `lead` (regente) ou `assistant` (auxiliar). Só aceita quem é professora ativa da escola. |
| `enrollments` | Matrículas. O aluno nunca é apagado ao sair: a matrícula muda de status. |

### Valores fixos (exibidos em PT-BR pelo `apps/web/src/lib/labels.ts`)

| Campo | Valores |
|---|---|
| `enrollments.status` | `pending` (reservada: pré-matrícula/rematrícula), `active`, `completed`, `transferred` (saiu para outra escola), `canceled` |
| `classes.stage` | `daycare` (creche), `preschool` (pré-escola), `elementary_early` (fundamental I), `elementary_late` (fundamental II), `high_school` (médio) |
| `classes.shift` | `morning`, `afternoon`, `full_time` (integral), `evening` |
| `student_guardians.relationship` | `mother`, `father`, `grandparent`, `uncle_aunt`, `stepparent`, `legal_guardian`, `other` |

## Regras garantidas pelo banco

- **Trava de escola (FK composta):** as tabelas-filhas apontam para `(institution_id, id)` da tabela-pai. Assim é impossível, por exemplo, matricular um aluno da Escola A numa turma da Escola B.
- **No máximo 1 matrícula ativa por aluno** (índice único parcial `where status = 'active'`). Matrícula `pending` pode coexistir, para a rematrícula do ano seguinte.
- **Matrícula encerrada exige `end_date`**, e `end_date >= start_date` (checks nomeados `enrollments_end_date_required_check` e `enrollments_end_after_start_check`).
- **Aluno ou turma com matrícula não pode ser apagado.** Apagar a escola apaga tudo dela (cascade).
- **`start_date` padrão = hoje no horário de Brasília**, não em UTC.
- **`class_teachers` só aceita professora ativa da escola** (trigger `check_class_teacher`, erro `23514` com dica em PT-BR).
- **Índice em todas as foreign keys** (o Postgres não cria sozinho).

## Funções auxiliares (schema `private`, não exposto pela API)

| Função | Responde |
|---|---|
| `private.teaches_class(turma)` | A usuária logada é professora ativa desta turma? |
| `private.teaches_student(aluno)` | A usuária logada é professora ativa de uma turma onde o aluno tem matrícula **ativa**? |
| `private.check_class_teacher()` | (trigger) Barra escalar em turma quem não é professora ativa da escola. |

As duas primeiras checam também `institution_users.active`: desativar o vínculo da professora corta o acesso na hora, mesmo que ela continue em `class_teachers`.

## Quem pode o quê

V ver · C criar · E editar · X apagar · — sem acesso

| Tabela | Diretora | Secretária | Professora | Financeiro |
|---|---|---|---|---|
| `students` | VCEX | VCE | V *(só das turmas dela)* | V |
| `student_health` | VCEX | VCE | V *(só das turmas dela)* | — |
| `guardians` | VCEX | VCE | — | V |
| `student_guardians` | VCEX | VCEX | — | V |
| `classes` | VCEX | VCE | V | V |
| `class_teachers` | VCEX | VCEX | V | V |
| `enrollments` | VCEX | VCE | V *(só ativas, das turmas dela)* | V |

- As policies usam `private.has_role` com os papéis da **equipe** (nunca `is_member`). O papel `guardian` não tem acesso a nada até existir o portal dos pais.
- Uma policy por ação; quando mais de um papel pode a mesma coisa, as condições ficam juntas com `or`.
- Defesa em camadas: `anon` não tem nenhuma permissão nessas tabelas, e `truncate` foi revogado de `authenticated` (truncate não passa pelo RLS).
- Saída de aluno = mudança de status da matrícula; apagar é só para corrigir cadastro errado (diretora).

## Auditoria

Todas as tabelas novas gravam em `audit_logs` (antes/depois de cada alteração, com o autor). Isso inclui a ficha de saúde: o log é visível só para a diretora e ninguém o altera pela API. A retenção dos logs será definida no tópico de LGPD.

## Como testar

1. Usuários de teste no painel (Authentication → Add user, "Auto Confirm User"): `diretora.a`, `professora.a`, `diretora.b`, `professora.b`, `financeiro.a` e (opcional) `secretaria.ab`, todos `@teste.dev`.
2. Rodar `supabase/seed.sql` inteiro no SQL Editor do `gschool-dev` (pode rodar mais de uma vez).
3. Rodar `supabase/tests/isolamento_academico.sql`. Resultado esperado: `TODOS OS TESTES PASSARAM`. Os testes da `secretaria.ab` aparecem como `PULADO` se ela não existir.

Cenário do seed (Escola A):

| Aluno | Turma | Situação | Professora A vê? |
|---|---|---|---|
| Ana (alergia a amendoim) | Maternal II A | ativa + rematrícula `pending` em Pré I A 2027 | sim |
| Bruno | Maternal II A | ativo | sim |
| Carla | Pré I B (sem professora) | ativa | não |
| Davi | Maternal II A | transferido em jun/2026 | não |
