import { router } from 'expo-router';
import { useState } from 'react';
import { View } from 'react-native';

import { Button, Field, Screen, Txt } from '@/components/ui';
import { space } from '@/theme';

import { requestRecovery } from './actions';

export function RecoverPasswordScreen() {
  return (
    <Screen centered>
      <RequestLink
        text="Digite o e-mail da sua conta. Enviaremos um link para criar outra senha."
        onBack={() => router.replace('/sign-in')}
      />
    </Screen>
  );
}

export function RequestLink({ text, onBack }: { text: string; onBack: () => void }) {
  const [email, setEmail] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [sent, setSent] = useState(false);

  async function submit() {
    if (busy) return;
    setSent(false);
    setBusy(true);
    try {
      const problem = await requestRecovery(email);
      setError(problem);
      setSent(!problem);
    } catch {
      setError('Algo deu errado. Tente novamente.');
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <View style={{ gap: space.xs, marginBottom: space.md }}>
        <Txt variant="title">Recuperar senha</Txt>
        <Txt variant="muted">{text}</Txt>
      </View>

      <Field
        label="E-mail"
        value={email}
        onChangeText={setEmail}
        onSubmitEditing={submit}
        autoCapitalize="none"
        autoCorrect={false}
        autoComplete="email"
        inputMode="email"
      />

      <View accessibilityLiveRegion="polite">
        {error ? <Txt variant="error">{error}</Txt> : null}
        {sent ? (
          <Txt>
            Se houver uma conta com este e-mail, você receberá um link. Se ele não chegar em alguns minutos, confira o
            spam. São poucos envios por hora, então espere uma hora antes de pedir outro.
          </Txt>
        ) : null}
      </View>

      <Button title="Enviar link" onPress={submit} busy={busy} />
      <Button title="Voltar" onPress={onBack} kind="plain" />
    </>
  );
}
