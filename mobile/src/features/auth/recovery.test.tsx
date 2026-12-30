import { AuthApiError, AuthRetryableFetchError, AuthSessionMissingError } from '@supabase/supabase-js';
import { fireEvent, render, screen } from '@testing-library/react-native';
import { router } from 'expo-router';

import { forgetRecoveryLink } from '@/lib/recovery-link';
import { recoveryClient, supabase } from '@/lib/supabase';

import { NewPasswordScreen } from './new-password-screen';
import { RecoverPasswordScreen } from './recover-password-screen';

jest.mock('expo-router', () => ({ router: { push: jest.fn(), replace: jest.fn() } }));
jest.mock('@/lib/recovery-link', () => ({ forgetRecoveryLink: jest.fn() }));
jest.mock('@/lib/supabase', () => ({
  supabase: { auth: { signOut: jest.fn() } },
  recoveryClient: {
    auth: { resetPasswordForEmail: jest.fn(), getSession: jest.fn(), setSession: jest.fn(), updateUser: jest.fn(), signOut: jest.fn() },
  },
}));

const auth = recoveryClient.auth as unknown as Record<
  'resetPasswordForEmail' | 'getSession' | 'setSession' | 'updateUser' | 'signOut',
  jest.Mock
>;
const mainSignOut = supabase.auth.signOut as jest.Mock;
const LINK = { accessToken: 'aaa', refreshToken: 'rrr' };
const SENT = /^Se houver uma conta com este e-mail/;

beforeEach(() => {
  jest.resetAllMocks();
  auth.getSession.mockResolvedValue({ data: { session: null }, error: null });
  auth.setSession.mockResolvedValue({ data: {}, error: null });
  auth.updateUser.mockResolvedValue({ data: {}, error: null });
  auth.signOut.mockResolvedValue({ error: null });
  mainSignOut.mockResolvedValue({ error: null });
});

describe('pedir o link', () => {
  async function ask(email: string) {
    await render(<RecoverPasswordScreen />);
    await fireEvent.changeText(screen.getByLabelText('E-mail'), email);
    await fireEvent.press(screen.getByRole('button', { name: 'Enviar link' }));
  }

  // O serviço só limita o reenvio para e-mails com conta. Um aviso diferente revelaria a conta (CON-2).
  test.each([
    ['pedido aceito', null],
    ['reenvio limitado', new AuthApiError('x', 429, 'over_email_send_rate_limit')],
  ])('a mensagem não revela se a conta existe: %s', async (_name, error) => {
    auth.resetPasswordForEmail.mockResolvedValue({ data: {}, error });
    await ask(' eu@exemplo.com ');
    expect(await screen.findByText(SENT)).toBeTruthy();
    expect(auth.resetPasswordForEmail.mock.calls[0][0]).toBe('eu@exemplo.com');
  });

  test.each([
    [new AuthRetryableFetchError('x', 0), /^Não foi possível falar com o serviço de login/],
    [new AuthApiError('x', 429, 'over_request_rate_limit'), /^Muitas tentativas seguidas/],
    [new AuthApiError('x', 500, 'unexpected_failure'), /^Não foi possível enviar o link/],
  ])('avisa quando o pedido não saiu (%#)', async (error, message) => {
    auth.resetPasswordForEmail.mockResolvedValue({ data: null, error });
    await ask('eu@exemplo.com');
    expect(await screen.findByText(message)).toBeTruthy();
    expect(screen.queryByText(SENT)).toBeNull();
  });

  test('não envia um e-mail inválido e permite voltar', async () => {
    await ask('sem-arroba');
    expect(screen.getByText('Digite um e-mail válido.')).toBeTruthy();
    expect(auth.resetPasswordForEmail).not.toHaveBeenCalled();
    await fireEvent.press(screen.getByRole('button', { name: 'Voltar' }));
    expect(router.replace).toHaveBeenCalledWith('/sign-in');
  });
});

describe('criar a nova senha', () => {
  const onDone = jest.fn();

  async function change(password: string, repeated = password) {
    await fireEvent.changeText(screen.getByLabelText('Nova senha'), password);
    await fireEvent.changeText(screen.getByLabelText('Repita a nova senha'), repeated);
    await fireEvent.press(screen.getByRole('button', { name: 'Salvar senha' }));
  }

  test('troca a senha, encerra as sessões e esquece o link', async () => {
    await render(<NewPasswordScreen link={LINK} onDone={onDone} />);
    await change('senha-nova');
    expect(await screen.findByText(/^Senha alterada/)).toBeTruthy();
    expect(auth.setSession).toHaveBeenCalledWith({ access_token: 'aaa', refresh_token: 'rrr' });
    expect(auth.updateUser).toHaveBeenCalledWith({ password: 'senha-nova' });
    expect(auth.signOut).toHaveBeenCalledWith({ scope: 'global' });
    expect(mainSignOut).toHaveBeenCalledWith({ scope: 'local' });
    expect(forgetRecoveryLink).toHaveBeenCalled();
    await fireEvent.press(screen.getByRole('button', { name: 'Entrar' }));
    expect(onDone).toHaveBeenCalled();
  });

  test('recusa senha curta ou diferente sem usar o link', async () => {
    await render(<NewPasswordScreen link={LINK} onDone={onDone} />);
    await change('1234567');
    expect(screen.getByText('A senha precisa ter 8 caracteres ou mais.')).toBeTruthy();
    await change('senha-nova', 'senha-nav0');
    expect(screen.getByText('As duas senhas estão diferentes.')).toBeTruthy();
    expect(auth.setSession).not.toHaveBeenCalled();
  });

  test('depois de uma senha recusada, dá para tentar outra com o mesmo link', async () => {
    auth.updateUser.mockResolvedValueOnce({ data: null, error: new AuthApiError('x', 422, 'same_password') });
    await render(<NewPasswordScreen link={LINK} onDone={onDone} />);
    await change('senha-antiga');
    expect(await screen.findByText('Escolha uma senha diferente da atual.')).toBeTruthy();
    expect(forgetRecoveryLink).not.toHaveBeenCalled();
    // O acesso do link já foi aceito: usá-lo de novo poderia invalidá-lo.
    auth.getSession.mockResolvedValue({ data: { session: {} }, error: null });
    await change('senha-nova');
    expect(await screen.findByText(/^Senha alterada/)).toBeTruthy();
    expect(auth.setSession).toHaveBeenCalledTimes(1);
  });

  test('sem internet, o link continua guardado', async () => {
    auth.setSession.mockResolvedValue({ data: {}, error: new AuthRetryableFetchError('x', 0) });
    await render(<NewPasswordScreen link={LINK} onDone={onDone} />);
    await change('senha-nova');
    expect(await screen.findByText(/^Não foi possível falar com o serviço de login/)).toBeTruthy();
    expect(auth.updateUser).not.toHaveBeenCalled();
    expect(forgetRecoveryLink).not.toHaveBeenCalled();
  });

  test.each([
    ['refresh_token_not_found', new AuthApiError('x', 400, 'refresh_token_not_found')],
    ['sessão encerrada', new AuthSessionMissingError()],
  ])('se o acesso não vale mais, oferece outro link: %s', async (_name, error) => {
    auth.setSession.mockResolvedValue({ data: {}, error });
    await render(<NewPasswordScreen link={LINK} onDone={onDone} />);
    await change('senha-nova');
    expect(await screen.findByText(/^Este link venceu ou já foi usado/)).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Enviar link' })).toBeTruthy();
    expect(forgetRecoveryLink).toHaveBeenCalled();
  });

  test('um link vencido já abre com o pedido de outro', async () => {
    await render(<NewPasswordScreen link="expired" onDone={onDone} />);
    expect(screen.getByText(/^Este link venceu ou já foi usado/)).toBeTruthy();
    expect(screen.queryByLabelText('Nova senha')).toBeNull();
    await fireEvent.press(screen.getByRole('button', { name: 'Voltar' }));
    expect(onDone).toHaveBeenCalled();
  });
});
