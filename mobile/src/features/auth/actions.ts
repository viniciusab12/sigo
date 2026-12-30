import { isAuthRetryableFetchError } from '@supabase/supabase-js';
import { Platform } from 'react-native';

import { forgetRecoveryLink, type RecoveryLink } from '@/lib/recovery-link';
import { recoveryClient, supabase } from '@/lib/supabase';

export const MIN_PASSWORD = 8;

const isEmail = (email: string) => /^\S+@\S+\.\S+$/.test(email.trim());
const INVALID_EMAIL = 'Digite um e-mail válido.';
const SHORT_PASSWORD = `A senha precisa ter ${MIN_PASSWORD} caracteres ou mais.`;
const WEAK_PASSWORD = 'Escolha uma senha mais difícil de adivinhar.';

/** Confere os campos antes de enviar. Devolve o problema ou null. */
export function validate(email: string, password: string, creating: boolean): string | null {
  if (!isEmail(email)) return INVALID_EMAIL;
  if (!password) return 'Digite a senha.';
  if (creating && password.length < MIN_PASSWORD) return SHORT_PASSWORD;
  return null;
}

const OFFLINE = 'Não foi possível falar com o serviço de login. Confira sua conexão.';
const TOO_MANY = 'Muitas tentativas seguidas. Espere alguns minutos e tente de novo.';

/** Devolve a mensagem de erro ou null. As mensagens não revelam se um e-mail tem conta (CON-1). */
export async function signIn(email: string, password: string): Promise<string | null> {
  const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
  if (!error) return null;
  if (isAuthRetryableFetchError(error)) return OFFLINE;
  if (error.status === 429) return TOO_MANY;
  if (error.code === 'email_not_confirmed') return 'Confirme sua conta pelo link enviado ao seu e-mail.';
  return 'E-mail ou senha incorretos.';
}

export type SignUpResult = { error: string } | { confirmEmail: boolean };

export async function signUp(email: string, password: string): Promise<SignUpResult> {
  const { data, error } = await supabase.auth.signUp({
    email: email.trim(),
    password,
    options: { emailRedirectTo: Platform.OS === 'web' ? window.location.origin : undefined },
  });
  if (!error || error.code === 'user_already_exists') return { confirmEmail: !data.session };
  if (isAuthRetryableFetchError(error)) return { error: OFFLINE };
  if (error.status === 429) return { error: TOO_MANY };
  if (error.code === 'signup_disabled') return { error: 'O cadastro de contas novas está fechado.' };
  if (error.code === 'weak_password') return { error: WEAK_PASSWORD };
  return { error: 'Não foi possível criar a conta. Confira os dados e tente de novo.' };
}

/** "local": sai deste aparelho mesmo sem internet. */
export const signOut = () => supabase.auth.signOut({ scope: 'local' });

/** Pede o link de recuperação. Devolve a mensagem de erro ou null. */
export async function requestRecovery(email: string): Promise<string | null> {
  if (!isEmail(email)) return INVALID_EMAIL;
  const { error } = await recoveryClient.auth.resetPasswordForEmail(email.trim(), {
    redirectTo: Platform.OS === 'web' ? window.location.origin : undefined,
  });
  // O serviço só limita o reenvio para e-mails com conta. Mostrar esse erro revelaria a conta (CON-2).
  if (!error || error.code === 'over_email_send_rate_limit') return null;
  if (isAuthRetryableFetchError(error)) return OFFLINE;
  if (error.status === 429) return TOO_MANY;
  return 'Não foi possível enviar o link. Tente novamente.';
}

export type ChangeResult = 'done' | 'expired' | { error: string };

/** Troca a senha com o acesso que veio no link e encerra as sessões de todos os aparelhos. */
export async function changePassword(
  link: Exclude<RecoveryLink, 'expired'>,
  password: string,
  repeated: string,
): Promise<ChangeResult> {
  if (password.length < MIN_PASSWORD) return { error: SHORT_PASSWORD };
  if (password !== repeated) return { error: 'As duas senhas estão diferentes.' };

  const { auth } = recoveryClient;
  // Em uma segunda tentativa, a sessão do link já está aberta neste cliente.
  const { data } = await auth.getSession();
  const opened = data.session
    ? null
    : (await auth.setSession({ access_token: link.accessToken, refresh_token: link.refreshToken })).error;
  const error = opened ?? (await auth.updateUser({ password })).error;

  if (error) {
    if (isAuthRetryableFetchError(error)) return { error: OFFLINE };
    if (error.status === 429) return { error: TOO_MANY };
    if (error.code === 'same_password') return { error: 'Escolha uma senha diferente da atual.' };
    if (error.code === 'weak_password') return { error: WEAK_PASSWORD };
    if (![400, 401, 403].includes(error.status ?? 0)) {
      return { error: 'Não foi possível trocar a senha. Tente novamente.' };
    }
    forgetRecoveryLink();
    return 'expired';
  }

  forgetRecoveryLink();
  await auth.signOut({ scope: 'global' });
  await signOut();
  return 'done';
}
