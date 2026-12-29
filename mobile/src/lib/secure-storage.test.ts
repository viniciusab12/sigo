import { secureStorage } from './secure-storage';

const mockStore = new Map<string, string>();

jest.mock('expo-secure-store', () => ({
  getItemAsync: async (k: string) => mockStore.get(k) ?? null,
  setItemAsync: async (k: string, v: string) => void mockStore.set(k, v),
  deleteItemAsync: async (k: string) => void mockStore.delete(k),
}));

beforeEach(() => mockStore.clear());

const long = 'ção🙂'.repeat(900);

test('guarda e devolve um valor maior que o limite por item', async () => {
  await secureStorage.setItem('s', long);
  expect(await secureStorage.getItem('s')).toBe(long);
  for (const part of mockStore.values()) expect(new TextEncoder().encode(part).length).toBeLessThanOrEqual(2048);
});

test('um valor menor substitui o anterior sem deixar sobras', async () => {
  await secureStorage.setItem('s', long);
  await secureStorage.setItem('s', 'curto');
  expect(await secureStorage.getItem('s')).toBe('curto');
  expect(mockStore.size).toBe(2);
});

test('ao sair, nada fica guardado', async () => {
  await secureStorage.setItem('s', long);
  await secureStorage.removeItem('s');
  expect(mockStore.size).toBe(0);
  expect(await secureStorage.getItem('s')).toBeNull();
});

test('gravação incompleta não devolve um valor quebrado', async () => {
  await secureStorage.setItem('s', long);
  mockStore.delete('s.1');
  expect(await secureStorage.getItem('s')).toBeNull();
});
