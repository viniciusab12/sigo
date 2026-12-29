import { createClient } from '@supabase/supabase-js';
import { AppState, Platform } from 'react-native';

import { config } from './config';
import { secureStorage } from './secure-storage';

const isWeb = Platform.OS === 'web';

/** Usado só para o login. Os dados do SIGO passam sempre pela API (decisão 003). */
export const supabase = createClient(config.supabaseUrl, config.supabaseKey, {
  auth: {
    storage: isWeb ? undefined : secureStorage, // na web, o armazenamento do navegador
    flowType: 'pkce', // o link do e-mail traz um código de uso único, e não o token
    detectSessionInUrl: isWeb,
  },
});

// No iPhone, a renovação do token para enquanto o app está em segundo plano.
if (!isWeb) {
  AppState.addEventListener('change', (state) => {
    if (state === 'active') supabase.auth.startAutoRefresh();
    else supabase.auth.stopAutoRefresh();
  });
}
