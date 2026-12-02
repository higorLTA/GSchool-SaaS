// Traduz erros do Supabase (banco e login) para mensagens em português.
// Regra: a tela NUNCA mostra o erro técnico em inglês para o usuário.

const GENERIC_MESSAGE = 'Ocorreu um erro inesperado. Tente novamente.'

// Códigos conhecidos -> mensagem amigável.
// Números = códigos do PostgreSQL; textos = códigos do Supabase Auth.
const MESSAGES_BY_CODE: Record<string, string> = {
  // Banco (PostgreSQL)
  '42501': 'Você não tem permissão para esta ação.', // bloqueado pelo RLS
  '23505': 'Já existe um registro com esses dados.', // unique
  '23503': 'Este registro está ligado a outros dados e não pode ser alterado.', // foreign key
  '23514': 'Algum dado não está no formato esperado.', // check
  PGRST301: 'Sua sessão expirou. Entre novamente.', // token vencido

  // Login (Supabase Auth)
  invalid_credentials: 'E-mail ou senha incorretos.',
  email_not_confirmed: 'Confirme seu e-mail antes de entrar.',
  over_request_rate_limit: 'Muitas tentativas. Aguarde alguns minutos e tente de novo.',
  user_banned: 'Este acesso está bloqueado. Fale com a direção da escola.',
  session_not_found: 'Sua sessão expirou. Entre novamente.',
}

type ErrorLike = { code?: string; message?: string }

export function translateError(error: unknown): string {
  if (error && typeof error === 'object') {
    const { code, message } = error as ErrorLike

    if (code && code in MESSAGES_BY_CODE) {
      return MESSAGES_BY_CODE[code]
    }
    if (message?.includes('Failed to fetch')) {
      return 'Sem conexão com o servidor. Verifique sua internet.'
    }
  }

  // Erro desconhecido: mostra o detalhe técnico no console (só em
  // desenvolvimento) para você investigar, e uma mensagem genérica na tela.
  if (import.meta.env.DEV) {
    console.error('[translateError] erro não mapeado:', error)
  }
  return GENERIC_MESSAGE
}
