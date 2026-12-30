import { isAuthRetryableFetchError } from '@supabase/supabase-js';
import { Platform } from 'react-native';

import { supabase } from '@/lib/supabase';

export const MIN_PASSWORD = 8;

/** Confere os campos antes de enviar. Devolve o problema ou null. */
export function validate(email: string, password: string, creating: boolean): string | null {
  if (!/^\S+@\S+\.\S+$/.test(email.trim())) return 'Digite um e-mail válido.';
  if (!password) return 'Digite a senha.';
  if (creating && password.length < MIN_PASSWORD) return `A senha precisa ter ${MIN_PASSWORD} caracteres ou mais.`;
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
  if (error.code === 'weak_password') return { error: 'Escolha uma senha mais difícil de adivinhar.' };
  return { error: 'Não foi possível criar a conta. Confira os dados e tente de novo.' };
}

/** "local": sai deste aparelho mesmo sem internet. */
export const signOut = () => supabase.auth.signOut({ scope: 'local' });
