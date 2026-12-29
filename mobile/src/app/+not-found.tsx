import { Redirect } from 'expo-router';

/** Endereço desconhecido volta ao início. */
export default function NotFound() {
  return <Redirect href="/" />;
}
