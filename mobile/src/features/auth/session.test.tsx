import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, render, screen } from '@testing-library/react-native';
import { Text } from 'react-native';

import { supabase } from '@/lib/supabase';

import { SessionProvider, useSession } from './session';

jest.mock('@/lib/supabase', () => ({ supabase: { auth: { onAuthStateChange: jest.fn() } } }));

function Probe() {
  const { loading, userId } = useSession();
  return <Text>{loading ? 'lendo' : (userId ?? 'ninguém')}</Text>;
}

test('trocar de pessoa ou sair apaga os dados guardados; renovar o token, não', async () => {
  let notify: (event: string, session: unknown) => void = () => {};
  (supabase.auth.onAuthStateChange as jest.Mock).mockImplementation((callback) => {
    notify = callback;
    return { data: { subscription: { unsubscribe: jest.fn() } } };
  });
  const client = new QueryClient();
  await render(
    <QueryClientProvider client={client}>
      <SessionProvider>
        <Probe />
      </SessionProvider>
    </QueryClientProvider>,
  );
  const login = (id: string | null) => act(async () => notify('E', id && { user: { id } }));

  expect(screen.getByText('lendo')).toBeTruthy();
  await login('ana');
  expect(screen.getByText('ana')).toBeTruthy();
  client.setQueryData(['x'], 'dado da ana');
  await login('ana');
  expect(client.getQueryData(['x'])).toBe('dado da ana');
  await login('bia');
  expect(client.getQueryData(['x'])).toBeUndefined();
  client.setQueryData(['x'], 'dado da bia');
  await login(null);
  expect(client.getQueryData(['x'])).toBeUndefined();
  expect(screen.getByText('ninguém')).toBeTruthy();
});
