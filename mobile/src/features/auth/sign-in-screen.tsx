import { router } from 'expo-router';
import { useState } from 'react';
import { View } from 'react-native';

import { Button, Field, Screen, Txt } from '@/components/ui';
import { space } from '@/theme';

import { signIn, signUp, validate } from './actions';

export function SignInScreen() {
  const [creating, setCreating] = useState(false);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  async function submit() {
    if (busy) return;
    setNotice(null);
    const problem = validate(email, password, creating);
    setError(problem);
    if (problem) return;

    setBusy(true);
    try {
      if (!creating) {
        setError(await signIn(email, password));
        return;
      }
      const result = await signUp(email, password);
      if ('error' in result) {
        setError(result.error);
      } else if (result.confirmEmail) {
        // O mesmo texto aparece se o e-mail já tiver conta.
        setNotice('Se este e-mail puder ser cadastrado, você receberá um link para confirmar a conta.');
        setCreating(false);
        setPassword('');
      }
    } catch {
      setError('Algo deu errado. Tente novamente.');
    } finally {
      setBusy(false);
    }
  }

  function switchMode() {
    setCreating(!creating);
    setError(null);
    setNotice(null);
  }

  return (
    <Screen centered>
      <View style={{ gap: space.xs, marginBottom: space.md }}>
        <Txt variant="title">SIGO</Txt>
        <Txt variant="muted">{creating ? 'Crie sua conta.' : 'Agenda, tarefas e estudos em um só lugar.'}</Txt>
      </View>

      <Field
        label="E-mail"
        value={email}
        onChangeText={setEmail}
        autoCapitalize="none"
        autoCorrect={false}
        autoComplete="email"
        inputMode="email"
      />
      <Field
        label="Senha"
        value={password}
        onChangeText={setPassword}
        onSubmitEditing={submit}
        secureTextEntry
        autoCapitalize="none"
        autoComplete={creating ? 'new-password' : 'current-password'}
      />

      <View accessibilityLiveRegion="polite">
        {error ? <Txt variant="error">{error}</Txt> : null}
        {notice ? <Txt>{notice}</Txt> : null}
      </View>

      <Button title={creating ? 'Criar conta' : 'Entrar'} onPress={submit} busy={busy} />
      {creating ? null : (
        <Button title="Esqueci minha senha" onPress={() => router.push('/recover-password')} kind="plain" />
      )}
      <Button title={creating ? 'Já tenho conta' : 'Criar uma conta'} onPress={switchMode} kind="plain" />
    </Screen>
  );
}
