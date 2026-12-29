import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, fireEvent, render, screen } from '@testing-library/react-native';

import { api, ApiError } from '@/lib/api';

import { TodayScreen } from './today-screen';

jest.mock('@/lib/supabase', () => ({ supabase: { auth: {} } }));
jest.mock('@/features/auth/session', () => ({ useSession: () => ({ loading: false, userId: 'u1' }) }));

const profile = {
  timezone: 'America/Sao_Paulo',
  sleep_start: '23:00:00',
  sleep_end: '07:00:00',
  daily_limit_minutes: 180,
  gap_minutes: 15,
  block_min_minutes: 30,
  block_max_minutes: 120,
  guaranteed_block: true,
  weight_urgency: 30,
  weight_importance: 25,
  weight_goal: 20,
  weight_effort: 15,
  weight_delay: 10,
};

let client: QueryClient;
beforeEach(() => {
  client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
});
afterEach(() => {
  client.clear();
  jest.restoreAllMocks();
});

const open = () =>
  render(
    <QueryClientProvider client={client}>
      <TodayScreen />
    </QueryClientProvider>,
  );

test('mostra o perfil que veio da API', async () => {
  jest.spyOn(api, 'profile').mockResolvedValue(profile);
  await open();
  expect(await screen.findByText('23:00 às 07:00')).toBeTruthy();
  expect(screen.getByText('30 min a 2h')).toBeTruthy();
});

test('mostra a falha e permite tentar de novo', async () => {
  const call = jest.spyOn(api, 'profile').mockRejectedValueOnce(new ApiError('unreachable', 'Sem servidor.'));
  await open();
  expect(await screen.findByText('Sem servidor.')).toBeTruthy();
  call.mockResolvedValueOnce(profile);
  await fireEvent.press(screen.getByRole('button', { name: 'Tentar novamente' }));
  expect(await screen.findByText('23:00 às 07:00')).toBeTruthy();
});

test('depois de 5 segundos, avisa que o servidor está iniciando', async () => {
  jest.useFakeTimers();
  jest.spyOn(api, 'profile').mockReturnValue(new Promise(() => {}));
  await open();
  expect(screen.queryByText(/servidor está iniciando/)).toBeNull();
  await act(async () => jest.advanceTimersByTime(5_000));
  expect(screen.getByText(/servidor está iniciando/)).toBeTruthy();
  jest.useRealTimers();
});
