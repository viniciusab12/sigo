// Última etapa da versão web publicada: limita de onde a página carrega código e com quem ela conversa.
// Se um código malicioso entrasse na página, não teria para onde enviar o token (docs/arquitetura.md, seção 5).
import { existsSync, readFileSync, writeFileSync } from 'node:fs';

const PAGE = 'dist/index.html';
const MARK = '<!-- CSP -->';

// A mesma ordem do Expo. Um valor já definido não é trocado pelo arquivo seguinte.
for (const file of ['.env.production.local', '.env.local', '.env.production', '.env']) {
  if (existsSync(file)) process.loadEnvFile(file);
}

function publicOrigin(name) {
  const value = process.env[name];
  if (!value?.startsWith('https://')) {
    throw new Error(`${name} precisa ser um endereço https:// na versão publicada. Confira mobile/.env.production`);
  }
  return new URL(value).origin;
}

const api = publicOrigin('EXPO_PUBLIC_API_URL');
const supabase = publicOrigin('EXPO_PUBLIC_SUPABASE_URL');

const policy = [
  "default-src 'none'",
  "script-src 'self'",
  "style-src 'self' 'unsafe-inline'", // o React Native Web cria os estilos dentro da página
  "img-src 'self' data:",
  "font-src 'self'",
  "manifest-src 'self'",
  `connect-src 'self' ${api} ${supabase}`,
  "base-uri 'none'",
  "form-action 'none'",
].join('; ');

const page = readFileSync(PAGE, 'utf8');
if (!page.includes(MARK)) throw new Error(`Marca ${MARK} não encontrada em ${PAGE}`);
// A política bloqueia código escrito dentro da página. Se uma versão nova do Expo passar a usar isso,
// a montagem para aqui, em vez de publicar uma tela em branco.
for (const [tag] of page.matchAll(/<script\b[^>]*>/gi)) {
  if (!/\ssrc="\/(?!\/)/i.test(tag)) throw new Error(`A política de segurança bloquearia este código: ${tag}`);
}
writeFileSync(PAGE, page.replace(MARK, `<meta http-equiv="Content-Security-Policy" content="${policy}" />`));
console.log(`Versão web pronta em dist. API: ${api}`);
