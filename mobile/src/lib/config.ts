import Constants from 'expo-constants';
import { Platform } from 'react-native';

function required(name: string, value: string | undefined): string {
  if (!value) throw new Error(`Falta ${name} no arquivo mobile/.env`);
  return value;
}

/**
 * No desenvolvimento, a API roda no mesmo computador que serve o app.
 * No navegador esse endereço é localhost; no iPhone é o IP do computador na rede.
 */
function developmentApiUrl(): string | undefined {
  if (!__DEV__) return undefined;
  const host =
    Platform.OS === 'web' ? window.location.hostname : Constants.expoConfig?.hostUri?.split(':')[0];
  return host && `http://${host}:8000`;
}

// O Expo troca estes nomes pelos valores ao montar o app, por isso cada um é escrito por extenso.
export const config = {
  supabaseUrl: required('EXPO_PUBLIC_SUPABASE_URL', process.env.EXPO_PUBLIC_SUPABASE_URL),
  supabaseKey: required(
    'EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY',
    process.env.EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  ),
  apiUrl: required('EXPO_PUBLIC_API_URL', process.env.EXPO_PUBLIC_API_URL || developmentApiUrl()),
};

// Uma chave administrativa no app daria a qualquer pessoa acesso a tudo.
if (!config.supabaseKey.startsWith('sb_publishable_')) {
  throw new Error('EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY precisa começar com sb_publishable_');
}
