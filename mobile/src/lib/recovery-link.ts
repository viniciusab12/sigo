import { Platform } from 'react-native';

/** O acesso temporário que vem no link do e-mail, ou "expired" se o link não vale mais. */
export type RecoveryLink = { accessToken: string; refreshToken: string } | 'expired';

const STORED = 'sigo-recovery-link';

/**
 * Lê o link de recuperação e o tira do endereço, para não ficar no histórico do navegador.
 *
 * O acesso fica guardado só nesta aba, até a senha ser trocada: o iPhone pode recarregar a página
 * enquanto a pessoa busca a senha em outro app, e o link só funciona uma vez.
 */
export function takeRecoveryLink(): RecoveryLink | null {
  if (Platform.OS !== 'web') return null;
  const params = new URLSearchParams(location.hash.slice(1));
  const accessToken = params.get('access_token');
  const refreshToken = params.get('refresh_token');

  if (params.get('type') === 'recovery' && accessToken && refreshToken) {
    const link = { accessToken, refreshToken };
    try {
      sessionStorage.setItem(STORED, JSON.stringify(link));
    } catch {
      // Sem armazenamento, o link vale até a página ser fechada ou recarregada.
    }
    cleanAddress();
    return link;
  }
  if (params.get('error_code')) {
    forgetRecoveryLink();
    cleanAddress();
    return 'expired';
  }
  try {
    return JSON.parse(sessionStorage.getItem(STORED) ?? 'null');
  } catch {
    return null;
  }
}

export function forgetRecoveryLink(): void {
  if (Platform.OS !== 'web') return;
  try {
    sessionStorage.removeItem(STORED);
  } catch {
    // Nada foi guardado.
  }
}

/**
 * O link com que o app foi aberto. É lido assim que este arquivo carrega, antes do roteador (index.js)
 * e do cliente de login, que recusaria o link e deixaria de abrir a sessão guardada.
 */
export const recoveryLink = takeRecoveryLink();

function cleanAddress() {
  history.replaceState(history.state, '', location.pathname + location.search);
}
