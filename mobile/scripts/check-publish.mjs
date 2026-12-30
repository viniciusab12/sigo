// Primeira etapa da publicação: só publica o código que está na main do GitHub, onde tudo passou pelas verificações.
import { execFileSync } from 'node:child_process';

const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).trim();

function stop(reason) {
  console.error(`\nNada foi publicado. ${reason}\n`);
  process.exit(1);
}

try {
  git('fetch', '--quiet', 'origin', 'main');
} catch {
  stop('Não foi possível consultar o GitHub. Confira a conexão.');
}

const changes = git('status', '--porcelain', '--', '.');
if (changes) stop(`Há mudanças na pasta mobile que não estão no GitHub:\n${changes}`);

if (git('rev-parse', 'HEAD') !== git('rev-parse', 'FETCH_HEAD')) {
  stop('Este código não é o da main. Execute git switch main e git pull.');
}
console.log(`Código aprovado: ${git('log', '-1', '--format=%h %s')}`);
