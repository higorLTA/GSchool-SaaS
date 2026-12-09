import type { Database } from '../types/database'

// Tipos vindos do banco: se um papel novo for criado numa migration,
// basta gerar os tipos de novo e o TypeScript vai apontar aqui
// que falta a tradução dele.
export type AppRole = Database['public']['Enums']['app_role']

// Os valores abaixo são texto com CHECK no banco (não são enum), então
// o tipo não é gerado automaticamente: declaramos os valores à mão.
// Se um CHECK mudar numa migration, atualize o tipo correspondente aqui.
export type InstitutionStatus = 'active' | 'suspended' | 'canceled'
export type EnrollmentStatus = 'pending' | 'active' | 'completed' | 'transferred' | 'canceled'
export type ClassStage = 'daycare' | 'preschool' | 'elementary_early' | 'elementary_late' | 'high_school'
export type ClassShift = 'morning' | 'afternoon' | 'full_time' | 'evening'
export type TeachingRole = 'lead' | 'assistant'
export type GuardianRelationship =
  | 'mother'
  | 'father'
  | 'grandparent'
  | 'uncle_aunt'
  | 'stepparent'
  | 'legal_guardian'
  | 'other'

// Record<Chave, Valor> obriga a ter UMA tradução para CADA valor possível.
// Se faltar alguma, o TypeScript acusa erro.
export const ROLE_LABELS: Record<AppRole, string> = {
  director: 'Diretora',
  secretary: 'Secretária',
  teacher: 'Professora',
  finance: 'Financeiro',
  guardian: 'Responsável',
}

export const INSTITUTION_STATUS_LABELS: Record<InstitutionStatus, string> = {
  active: 'Ativa',
  suspended: 'Suspensa',
  canceled: 'Cancelada',
}

export const ENROLLMENT_STATUS_LABELS: Record<EnrollmentStatus, string> = {
  pending: 'Reservada',
  active: 'Ativa',
  completed: 'Concluída',
  transferred: 'Transferida',
  canceled: 'Cancelada',
}

export const CLASS_STAGE_LABELS: Record<ClassStage, string> = {
  daycare: 'Creche',
  preschool: 'Pré-escola',
  elementary_early: 'Fundamental I',
  elementary_late: 'Fundamental II',
  high_school: 'Ensino Médio',
}

export const CLASS_SHIFT_LABELS: Record<ClassShift, string> = {
  morning: 'Manhã',
  afternoon: 'Tarde',
  full_time: 'Integral',
  evening: 'Noite',
}

export const TEACHING_ROLE_LABELS: Record<TeachingRole, string> = {
  lead: 'Regente',
  assistant: 'Auxiliar',
}

export const GUARDIAN_RELATIONSHIP_LABELS: Record<GuardianRelationship, string> = {
  mother: 'Mãe',
  father: 'Pai',
  grandparent: 'Avó/Avô',
  uncle_aunt: 'Tia/Tio',
  stepparent: 'Madrasta/Padrasto',
  legal_guardian: 'Tutor(a) legal',
  other: 'Outro',
}

export function roleLabel(role: AppRole): string {
  return ROLE_LABELS[role]
}

export function institutionStatusLabel(status: InstitutionStatus): string {
  return INSTITUTION_STATUS_LABELS[status]
}
