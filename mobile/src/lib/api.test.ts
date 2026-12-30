import { AuthApiError, AuthRetryableFetchError, AuthUnknownError } from '@supabase/supabase-js';

import { api } from './api';
import { supabase } from './supabase';

jest.mock('./supabase', () => ({
  supabase: { auth: { getSession: jest.fn(), refreshSession: jest.fn(), signOut: jest.fn() } },
}));

const auth = supabase.auth as unknown as Record<'getSession' | 'refreshSession' | 'signOut', jest.Mock>;
const fetchMock = jest.fn();
const session = (token: string) => ({ data: { session: { access_token: token } }, error: null });
const reply = (status: number, body: unknown) => ({ status, ok: status < 400, json: async () => body });
const tokens = () => fetchMock.mock.calls.map(([, options]) => options.headers.Authorization);

beforeEach(() => {
  jest.resetAllMocks();
  globalThis.fetch = fetchMock;
  auth.getSession.mockResolvedValue(session('velho'));
});

test('envia o token e devolve os dados', async () => {
  fetchMock.mockResolvedValue(reply(200, { timezone: 'x' }));
  expect(await api.profile()).toEqual({ timezone: 'x' });
  expect(fetchMock.mock.calls[0][0]).toBe('https://api.exemplo/v1/profile');
  expect(tokens()).toEqual(['Bearer velho']);
});

test('com 401, renova o token e repete uma vez', async () => {
  fetchMock.mockResolvedValueOnce(reply(401, {})).mockResolvedValueOnce(reply(200, { ok: true }));
  auth.refreshSession.mockResolvedValue(session('novo'));
  expect(await api.profile()).toEqual({ ok: true });
  expect(tokens()).toEqual(['Bearer velho', 'Bearer novo']);
  expect(auth.signOut).not.toHaveBeenCalled();
});

test('se o token novo também for recusado, sai da conta', async () => {
  fetchMock.mockResolvedValue(reply(401, { code: 'invalid_token', message: 'Entre novamente.' }));
  auth.refreshSession.mockResolvedValue(session('novo'));
  await expect(api.profile()).rejects.toMatchObject({ code: 'invalid_token' });
  expect(fetchMock).toHaveBeenCalledTimes(2);
  expect(auth.signOut).toHaveBeenCalledWith({ scope: 'local' });
});

const notRenewed = (error: Error) => ({ data: { session: null }, error });

test('se o Supabase recusar a renovação, sai da conta', async () => {
  fetchMock.mockResolvedValue(reply(401, { code: 'invalid_token', message: 'Entre novamente.' }));
  auth.refreshSession.mockResolvedValue(notRenewed(new AuthApiError('x', 400, 'refresh_token_not_found')));
  await expect(api.profile()).rejects.toMatchObject({ code: 'invalid_token' });
  expect(fetchMock).toHaveBeenCalledTimes(1);
  expect(auth.signOut).toHaveBeenCalledWith({ scope: 'local' });
});

test.each([
  ['sem internet', new AuthRetryableFetchError('x', 0)],
  ['Supabase fora do ar', new AuthRetryableFetchError('x', 503)],
  ['muitos pedidos', new AuthApiError('x', 429, 'over_request_rate_limit')],
  ['resposta ilegível', new AuthUnknownError('x', new Error())],
])('renovação que falha por motivo passageiro não tira da conta: %s', async (_name, error) => {
  fetchMock.mockResolvedValue(reply(401, { code: 'invalid_token', message: 'Entre novamente.' }));
  auth.refreshSession.mockResolvedValue(notRenewed(error));
  await expect(api.profile()).rejects.toMatchObject({ code: 'auth_unavailable' });
  expect(auth.signOut).not.toHaveBeenCalled();
});

test('falha do servidor ou da rede não tira a pessoa da conta', async () => {
  fetchMock.mockResolvedValueOnce(reply(503, { code: 'auth_unavailable', message: 'm', request_id: 'r1' }));
  await expect(api.profile()).rejects.toMatchObject({ code: 'auth_unavailable', message: 'm', requestId: 'r1' });
  fetchMock.mockRejectedValueOnce(new TypeError('network'));
  await expect(api.profile()).rejects.toMatchObject({ code: 'unreachable' });
  fetchMock.mockResolvedValueOnce({ status: 502, ok: false, json: async () => JSON.parse('<html>') });
  await expect(api.profile()).rejects.toMatchObject({ code: 'unknown' });
  expect(auth.signOut).not.toHaveBeenCalled();
});

test('sem sessão, nem chama a API', async () => {
  auth.getSession.mockResolvedValue({ data: { session: null }, error: null });
  await expect(api.profile()).rejects.toMatchObject({ code: 'invalid_token' });
  expect(fetchMock).not.toHaveBeenCalled();
});

test('encerra a espera depois de 90 segundos', async () => {
  jest.useFakeTimers();
  fetchMock.mockImplementation(
    (_url, { signal }) => new Promise((_, reject) => signal.addEventListener('abort', () => reject(new Error()))),
  );
  const result = expect(api.profile()).rejects.toMatchObject({ code: 'timeout' });
  await jest.advanceTimersByTimeAsync(90_000);
  await result;
  jest.useRealTimers();
});
