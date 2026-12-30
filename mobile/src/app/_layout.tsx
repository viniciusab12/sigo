import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { useEffect, useState } from 'react';

import { Loading, Screen } from '@/components/ui';
import { NewPasswordScreen } from '@/features/auth/new-password-screen';
import { SessionProvider, useSession } from '@/features/auth/session';
import { ApiError } from '@/lib/api';
import { openLatestVersion } from '@/lib/latest-version';
import { recoveryLink } from '@/lib/recovery-link';

const MINUTE = 60_000;

function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 5 * MINUTE,
        // Só vale insistir quando a causa pode passar sozinha.
        retry: (count, error) =>
          count < 1 && !(error instanceof ApiError && ['invalid_token', 'timeout'].includes(error.code)),
      },
    },
  });
}

export default function RootLayout() {
  const [queryClient] = useState(createQueryClient);
  useEffect(() => {
    void openLatestVersion();
  }, []);
  return (
    <QueryClientProvider client={queryClient}>
      <SessionProvider>
        <StatusBar style="auto" />
        <Navigation />
      </SessionProvider>
    </QueryClientProvider>
  );
}

function Navigation() {
  const { loading, userId } = useSession();
  const [link, setLink] = useState(recoveryLink);
  if (loading) {
    return (
      <Screen centered>
        <Loading />
      </Screen>
    );
  }
  if (link) return <NewPasswordScreen link={link} onDone={() => setLink(null)} />;
  return (
    <Stack screenOptions={{ headerShown: false }}>
      <Stack.Protected guard={!!userId} redirectTo="sign-in">
        <Stack.Screen name="index" />
      </Stack.Protected>
      <Stack.Protected guard={!userId} redirectTo="index">
        <Stack.Screen name="sign-in" />
        <Stack.Screen name="recover-password" />
      </Stack.Protected>
    </Stack>
  );
}
