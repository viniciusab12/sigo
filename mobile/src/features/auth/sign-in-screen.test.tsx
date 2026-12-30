import { AuthApiError, AuthRetryableFetchError } from '@supabase/supabase-js';
import { fireEvent, render, screen } from '@testing-library/react-native';
import { router } from 'expo-router';

import { supabase } from '@/lib/supabase';

import { SignInScreen } from './sign-in-screen';

jest.mock('expo-router', () => ({ router: { push: jest.fn() } }));
jest.mock('@/lib/supabase', () => ({
  supabase: { auth: { signInWithPassword: jest.fn(), signUp: jest.fn() } },
}));

const auth = supabase.auth as unknown as Record<'signInWithPassword' | 'signUp', jest.Mock>;

beforeEach(() => jest.resetAllMocks());

async function fill(email: string, password: string, button: string) {
  await fireEvent.changeText(screen.getByLabelText('E-mail'), email);
  await fireEvent.changeText(screen.getByLabelText('Senha'), password);
  await fireEvent.press(screen.getByRole('button', { name: button }));
}

test('entra com e-mail e senha', async () => {
  auth.signInWithPassword.mockResolvedValue({ error: null });
  await render(<SignInScreen />);
  await fill(' eu@exemplo.com ', 'senha-longa', 'Entrar');
  expect(auth.signInWithPassword).toHaveBeenCalledWith({ email: 'eu@exemplo.com', password: 'senha-longa' });
});

test.each([
  [new AuthApiError('x', 400, 'invalid_credentials'), 'E-mail ou senha incorretos.'],
  [new AuthApiError('x', 400, 'user_not_found'), 'E-mail ou senha incorretos.'],
  [new AuthApiError('x', 400, 'email_not_confirmed'), 'Confirme sua conta pelo link enviado ao seu e-mail.'],
  [new AuthApiError('x', 429, 'over_request_rate_limit'), 'Muitas tentativas seguidas. Espere alguns minutos e tente de novo.'],
  [new AuthRetryableFetchError('x', 0), 'Não foi possível falar com o serviço de login. Confira sua conexão.'],
])('mostra a mensagem certa para cada falha (%#)', async (error, message) => {
  auth.signInWithPassword.mockResolvedValue({ error });
  await render(<SignInScreen />);
  await fill('eu@exemplo.com', 'errada', 'Entrar');
  expect(await screen.findByText(message)).toBeTruthy();
});

test('não envia dados incompletos', async () => {
  await render(<SignInScreen />);
  await fill('sem-arroba', 'x', 'Entrar');
  expect(screen.getByText('Digite um e-mail válido.')).toBeTruthy();
  await fireEvent.press(screen.getByRole('button', { name: 'Criar uma conta' }));
  await fill('eu@exemplo.com', '1234567', 'Criar conta');
  expect(screen.getByText('A senha precisa ter 8 caracteres ou mais.')).toBeTruthy();
  expect(auth.signInWithPassword).not.toHaveBeenCalled();
  expect(auth.signUp).not.toHaveBeenCalled();
});

test('com o cadastro fechado, explica o motivo', async () => {
  const error = new AuthApiError('x', 422, 'signup_disabled');
  auth.signUp.mockResolvedValue({ data: { session: null }, error });
  await render(<SignInScreen />);
  await fireEvent.press(screen.getByRole('button', { name: 'Criar uma conta' }));
  await fill('eu@exemplo.com', 'senha-longa', 'Criar conta');
  expect(await screen.findByText('O cadastro de contas novas está fechado.')).toBeTruthy();
});

test.each([
  ['conta nova', { data: { session: null }, error: null }],
  ['e-mail já usado', { data: { session: null }, error: new AuthApiError('x', 422, 'user_already_exists') }],
])('o cadastro não revela se o e-mail existe: %s', async (_name, result) => {
  auth.signUp.mockResolvedValue(result);
  await render(<SignInScreen />);
  await fireEvent.press(screen.getByRole('button', { name: 'Criar uma conta' }));
  await fill('eu@exemplo.com', 'senha-longa', 'Criar conta');
  expect(await screen.findByText(/^Se este e-mail puder ser cadastrado/)).toBeTruthy();
});

test('leva à recuperação de senha', async () => {
  await render(<SignInScreen />);
  await fireEvent.press(screen.getByRole('button', { name: 'Esqueci minha senha' }));
  expect(router.push).toHaveBeenCalledWith('/recover-password');
});
