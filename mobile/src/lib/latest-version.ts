import { Platform } from 'react-native';

const SEEN = 'sigo-latest-version';

/**
 * A hospedagem deixa o navegador guardar a página por uma hora. Sem isto, uma correção publicada
 * demoraria a chegar. Ao abrir, o app pede a página de novo e se recarrega se o código mudou.
 */
export async function openLatestVersion(): Promise<void> {
  if (Platform.OS !== 'web' || __DEV__) return;
  try {
    // "reload" ignora a página guardada e põe a nova no lugar dela.
    const response = await fetch(window.location.pathname, { cache: 'reload' });
    if (!response.ok) return;
    const scripts = [...(await response.text()).matchAll(/<script src="([^"]+)"/g)].map((match) => match[1]);
    if (scripts.every((src) => document.querySelector(`script[src="${src}"]`))) return;

    // Uma tentativa por versão: se algo der errado, o app não fica recarregando sem parar.
    const latest = scripts.join();
    if (sessionStorage.getItem(SEEN) === latest) return;
    sessionStorage.setItem(SEEN, latest);
    window.location.reload();
  } catch {
    // Sem internet ou sem armazenamento: continua com a versão que já abriu.
  }
}
