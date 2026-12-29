import * as SecureStore from 'expo-secure-store';

/**
 * Guarda a sessão na área protegida do iPhone.
 * Ela é maior que o limite recomendado por item (2048 bytes), então é dividida em partes.
 */
const PART = 600; // caracteres; mesmo com acentos, cada parte fica abaixo do limite

const partKey = (key: string, index: number) => `${key}.${index}`;

async function countParts(key: string): Promise<number> {
  return Number(await SecureStore.getItemAsync(key)) || 0;
}

export const secureStorage = {
  async getItem(key: string): Promise<string | null> {
    const total = await countParts(key);
    if (!total) return null;
    const parts = await Promise.all(
      Array.from({ length: total }, (_, i) => SecureStore.getItemAsync(partKey(key, i))),
    );
    // Falta uma parte: a gravação foi interrompida. Melhor pedir o login de novo.
    return parts.includes(null) ? null : parts.join('');
  },

  async setItem(key: string, value: string): Promise<void> {
    await secureStorage.removeItem(key);
    const total = Math.ceil(value.length / PART);
    for (let i = 0; i < total; i++) {
      await SecureStore.setItemAsync(partKey(key, i), value.slice(i * PART, (i + 1) * PART));
    }
    // O total é gravado por último: sem ele, partes soltas são ignoradas.
    await SecureStore.setItemAsync(key, String(total));
  },

  async removeItem(key: string): Promise<void> {
    const total = await countParts(key);
    await SecureStore.deleteItemAsync(key);
    for (let i = 0; i < total; i++) await SecureStore.deleteItemAsync(partKey(key, i));
  },
};
