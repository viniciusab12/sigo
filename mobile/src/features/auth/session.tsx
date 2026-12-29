import { useQueryClient } from '@tanstack/react-query';
import { createContext, type ReactNode, useContext, useEffect, useRef, useState } from 'react';

import { supabase } from '@/lib/supabase';

type SessionState = { loading: boolean; userId: string | null };

const SessionContext = createContext<SessionState>({ loading: true, userId: null });

export const useSession = () => useContext(SessionContext);

/** Acompanha quem está conectado. Se a pessoa muda ou sai, os dados guardados são apagados. */
export function SessionProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient();
  const [state, setState] = useState<SessionState>({ loading: true, userId: null });
  const lastUser = useRef<string | null>(null);

  useEffect(() => {
    // O primeiro aviso, INITIAL_SESSION, chega assim que a sessão guardada é lida.
    const { data } = supabase.auth.onAuthStateChange((_event, session) => {
      const userId = session?.user.id ?? null;
      if (lastUser.current !== userId) queryClient.clear();
      lastUser.current = userId;
      setState((now) => (!now.loading && now.userId === userId ? now : { loading: false, userId }));
    });
    return () => data.subscription.unsubscribe();
  }, [queryClient]);

  return <SessionContext.Provider value={state}>{children}</SessionContext.Provider>;
}
