// Formatação de dados para exibição no padrão brasileiro.
// O banco guarda tudo "cru" (só dígitos, datas em UTC);
// a máscara e o fuso horário são aplicados só na tela.

const TIME_ZONE = 'America/Sao_Paulo'

// ---------- Texto ----------

/** Remove tudo que não é dígito: "(11) 9876-5432" -> "1198765432" */
export function onlyDigits(value: string): string {
  return value.replace(/\D/g, '')
}

// ---------- CNPJ (numérico e alfanumérico) ----------

/** Deixa só 0-9 e A-Z, em maiúsculas: "12.abc.345/01de-35" -> "12ABC34501DE35" */
export function normalizeCnpj(value: string): string {
  return value.toUpperCase().replace(/[^0-9A-Z]/g, '')
}

/** "11222333000181" -> "11.222.333/0001-81" (se não tiver 14 caracteres, devolve como veio) */
export function formatCnpj(value: string): string {
  const v = normalizeCnpj(value)
  if (v.length !== 14) return value
  return `${v.slice(0, 2)}.${v.slice(2, 5)}.${v.slice(5, 8)}/${v.slice(8, 12)}-${v.slice(12)}`
}

const CNPJ_WEIGHTS_1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]
const CNPJ_WEIGHTS_2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]

// Módulo 11 da Receita. Cada caractere vale (código ASCII - 48):
// '0'..'9' -> 0..9 (igual ao CNPJ antigo) e 'A'..'Z' -> 17..42.
function cnpjCheckDigit(base: string, weights: number[]): number {
  const sum = weights.reduce((acc, weight, i) => acc + (base.charCodeAt(i) - 48) * weight, 0)
  const rest = sum % 11
  return rest < 2 ? 0 : 11 - rest
}

/** Confere formato e dígitos verificadores (aceita CNPJ numérico e alfanumérico). */
export function isValidCnpj(value: string): boolean {
  const v = normalizeCnpj(value)
  if (!/^[0-9A-Z]{12}[0-9]{2}$/.test(v)) return false // 12 alfanuméricos + 2 dígitos
  if (/^(\d)\1{13}$/.test(v)) return false // 00000000000000, 11111111111111...
  const base = v.slice(0, 12)
  const dv1 = cnpjCheckDigit(base, CNPJ_WEIGHTS_1)
  const dv2 = cnpjCheckDigit(base + dv1, CNPJ_WEIGHTS_2)
  return v.endsWith(`${dv1}${dv2}`)
}

// ---------- Telefone (guardado como 55 + DDD + número) ----------

/** "5511987654321" -> "(11) 98765-4321" | "551134567890" -> "(11) 3456-7890" */
export function formatPhone(value: string): string {
  const digits = onlyDigits(value)
  const local = digits.startsWith('55') && digits.length >= 12 ? digits.slice(2) : digits
  if (local.length === 11) return `(${local.slice(0, 2)}) ${local.slice(2, 7)}-${local.slice(7)}`
  if (local.length === 10) return `(${local.slice(0, 2)}) ${local.slice(2, 6)}-${local.slice(6)}`
  return value
}

// ---------- Datas e dinheiro ----------

// Intl é o "tradutor de formatos" nativo do JavaScript.
// Criamos os formatadores uma vez só e reapriveitamos (é mais rápido).
const dateFormatter = new Intl.DateTimeFormat('pt-BR', {
  timeZone: TIME_ZONE,
  day: '2-digit',
  month: '2-digit',
  year: 'numeric',
})

const dateTimeFormatter = new Intl.DateTimeFormat('pt-BR', {
  timeZone: TIME_ZONE,
  dateStyle: 'short',
  timeStyle: 'short',
})

const currencyFormatter = new Intl.NumberFormat('pt-BR', {
  style: 'currency',
  currency: 'BRL',
})

/**
 * Data no formato dd/mm/aaaa.
 * - "2026-11-27" (coluna date, sem hora): só reorganiza o texto.
 * - "2026-11-27T02:00:00Z" (coluna timestamptz): converte para o horário de Brasília.
 */
export function formatDate(value: string | Date): string {
  if (typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value)) {
    const [year, month, day] = value.split('-')
    return `${day}/${month}/${year}`
  }
  return dateFormatter.format(new Date(value))
}

/** "2026-11-27T18:45:00Z" -> "27/11/2026, 15:45" (horário de Brasília) */
export function formatDateTime(value: string | Date): string {
  return dateTimeFormatter.format(new Date(value))
}

/** 1234.5 -> "R$ 1.234,50" */
export function formatCurrency(value: number): string {
  return currencyFormatter.format(value)
}
