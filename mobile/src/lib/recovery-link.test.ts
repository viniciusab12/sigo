import { Platform } from 'react-native';

import { forgetRecoveryLink, takeRecoveryLink } from './recovery-link';

const SESSION = '#access_token=aaa&expires_in=3600&refresh_token=rrr&sb=&token_type=bearer&type=recovery';

let saved: Record<string, string>;
let page: { hash: string; pathname: string; search: string };
const replaceState = jest.fn();

beforeEach(() => {
  Platform.OS = 'web';
  saved = {};
  page = { hash: '', pathname: '/', search: '' };
  replaceState.mockReset();
  Object.assign(globalThis, {
    location: page,
    history: { state: null, replaceState },
    sessionStorage: {
      getItem: (key: string) => saved[key] ?? null,
      setItem: (key: string, value: string) => void (saved[key] = value),
      removeItem: (key: string) => void delete saved[key],
    },
  });
});

test('lê o acesso do link e o tira do endereço', () => {
  page.hash = SESSION;
  expect(takeRecoveryLink()).toEqual({ accessToken: 'aaa', refreshToken: 'rrr' });
  expect(replaceState).toHaveBeenCalledWith(null, '', '/');
});

test('continua valendo se a página recarregar, até ser esquecido', () => {
  page.hash = SESSION;
  takeRecoveryLink();
  page.hash = '';
  expect(takeRecoveryLink()).toEqual({ accessToken: 'aaa', refreshToken: 'rrr' });
  forgetRecoveryLink();
  expect(takeRecoveryLink()).toBeNull();
});

test('reconhece um link vencido e não o repete ao recarregar', () => {
  page.hash = '#error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid&sb=';
  expect(takeRecoveryLink()).toBe('expired');
  expect(replaceState).toHaveBeenCalled();
  page.hash = '';
  expect(takeRecoveryLink()).toBeNull();
});

test('um link vencido descarta o acesso guardado de um link anterior', () => {
  page.hash = SESSION;
  takeRecoveryLink();
  page.hash = '#error=access_denied&error_code=otp_expired';
  expect(takeRecoveryLink()).toBe('expired');
  page.hash = '';
  expect(takeRecoveryLink()).toBeNull();
});

test.each(['', '#secao', '#access_token=aaa&refresh_token=rrr&type=signup', '#access_token=aaa&type=recovery'])(
  'não mexe em outros endereços: %s',
  (hash) => {
    page.hash = hash;
    expect(takeRecoveryLink()).toBeNull();
    expect(replaceState).not.toHaveBeenCalled();
  },
);

test('sem armazenamento, o link ainda funciona; no app nativo, nada é lido', () => {
  page.hash = SESSION;
  Object.assign(globalThis, {
    sessionStorage: { setItem: () => { throw new Error('bloqueado'); }, getItem: () => { throw new Error('bloqueado'); } },
  });
  expect(takeRecoveryLink()).toEqual({ accessToken: 'aaa', refreshToken: 'rrr' });
  Platform.OS = 'ios';
  expect(takeRecoveryLink()).toBeNull();
});
