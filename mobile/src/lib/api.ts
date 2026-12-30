import type { components } from './api-types';
import { config } from './config';
import { supabase } from './supabase';

export type Profile = components['schemas']['ProfileOut'];

const TIMEOUT_MS = 90_000; // o servidor gratuito pode levar mais de um minuto para acordar

/** Erro com texto pronto para a tela. O app decide o que fazer pelo code. */
export class ApiError extends Error {
  constructor(
    readonly code: string,
    message: string,
    readonly requestId?: string,
  ) {
    super(message);
    this.name = 'ApiError';
  }
}

async function send(path: string, token: string): Promise<Response> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), TIMEOUT_MS);
  try {
    return await fetch(config.apiUrl + path, {
      headers: { Authorization: `Bearer ${token}` },
      signal: controller.signal,
    });
  } catch {
    if (controller.signal.aborted) {
      throw new ApiError('timeout', 'O servidor demorou demais para responder. Tente novamente.');
    }
    throw new ApiError('unreachable', 'Não foi possível falar com o servidor. Confira sua conexão.');
  } finally {
    clearTimeout(timer);
  }
}

async function toError(response: Response): Promise<ApiError> {
  const body = await response.json().catch(() => null);
  return new ApiError(
    body?.code ?? 'unknown',
    body?.message ?? 'Algo deu errado. Tente novamente.',
    body?.request_id,
  );
}

const sessionUnconfirmed = () =>
  new ApiError('auth_unavailable', 'Não foi possível confirmar sua sessão. Tente novamente.');

/** Respostas em que o Supabase recusa a renovação. As outras falhas podem passar sozinhas. */
const REFUSED = [400, 401, 403];

async function get<T>(path: string): Promise<T> {
  const { data, error } = await supabase.auth.getSession();
  if (error) throw sessionUnconfirmed();
  if (!data.session) throw new ApiError('invalid_token', 'Entre novamente.');

  let response = await send(path, data.session.access_token);
  if (response.status === 401) {
    // Renova o token e repete uma vez. Só uma recusa clara, do Supabase ou da API, leva de volta ao login.
    const renewed = await supabase.auth.refreshSession();
    if (renewed.data.session) response = await send(path, renewed.data.session.access_token);
    else if (!REFUSED.includes(renewed.error?.status ?? 0)) throw sessionUnconfirmed();
    if (response.status === 401) await supabase.auth.signOut({ scope: 'local' });
  }
  if (!response.ok) throw await toError(response);
  return (await response.json()) as T;
}

export const api = {
  profile: () => get<Profile>('/v1/profile'),
};
