import type { Database } from '../types/database'

// Tipos vindos do banco: se um papel novo for criado numa migration,
// basta gerar os tipos de novo e o TypeScript vai apontar aqui
// que falta a tradução dele.
export type AppRole = Database['public']['Enums']['app_role']

// "status" é texto com CHECK no banco (não é enum), então o tipo
// não é gerado automaticamente: declaramos os valores possíveis à mão.
export type InstitutionStatus = 'active' | 'suspended' | 'canceled'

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

export function roleLabel(role: AppRole): string {
  return ROLE_LABELS[role]
}

export function institutionStatusLabel(status: InstitutionStatus): string {
  return INSTITUTION_STATUS_LABELS[status]
}
