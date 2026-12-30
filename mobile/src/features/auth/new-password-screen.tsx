import { useState } from 'react';
import { View } from 'react-native';

import { Button, Field, Screen, Txt } from '@/components/ui';
import { forgetRecoveryLink, type RecoveryLink } from '@/lib/recovery-link';
import { space } from '@/theme';

import { changePassword, MIN_PASSWORD } from './actions';
import { RequestLink } from './recover-password-screen';

/** Aberta pelo link do e-mail, no lugar das outras telas, até a pessoa terminar ou desistir. */
export function NewPasswordScreen({ link, onDone }: { link: RecoveryLink; onDone: () => void }) {
  const [password, setPassword] = useState('');
  const [repeated, setRepeated] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [step, setStep] = useState<'form' | 'done' | 'expired'>(link === 'expired' ? 'expired' : 'form');

  async function submit() {
    if (busy || link === 'expired') return;
    setBusy(true);
    try {
      const result = await changePassword(link, password, repeated);
      if (typeof result === 'object') {
        setError(result.error);
      } else {
        setStep(result);
      }
    } catch {
      setError('Algo deu errado. Tente novamente.');
    } finally {
      setBusy(false);
    }
  }

  function giveUp() {
    forgetRecoveryLink();
    onDone();
  }

  if (step === 'expired') {
    return (
      <Screen centered>
        <RequestLink text="Este link venceu ou já foi usado. Digite seu e-mail para receber outro." onBack={onDone} />
      </Screen>
    );
  }

  if (step === 'done') {
    return (
      <Screen centered>
        <Txt variant="title">Nova senha</Txt>
        <View accessibilityLiveRegion="polite">
          <Txt>Senha alterada. Em todos os aparelhos, será preciso entrar de novo com a senha nova.</Txt>
        </View>
        <Button title="Entrar" onPress={onDone} />
      </Screen>
    );
  }

  return (
    <Screen centered>
      <View style={{ gap: space.xs, marginBottom: space.md }}>
        <Txt variant="title">Nova senha</Txt>
        <Txt variant="muted">{`Use ${MIN_PASSWORD} caracteres ou mais.`}</Txt>
      </View>

      <Field
        label="Nova senha"
        value={password}
        onChangeText={setPassword}
        secureTextEntry
        autoCapitalize="none"
        autoComplete="new-password"
      />
      <Field
        label="Repita a nova senha"
        value={repeated}
        onChangeText={setRepeated}
        onSubmitEditing={submit}
        secureTextEntry
        autoCapitalize="none"
        autoComplete="new-password"
      />

      <View accessibilityLiveRegion="polite">{error ? <Txt variant="error">{error}</Txt> : null}</View>

      <Button title="Salvar senha" onPress={submit} busy={busy} />
      <Button title="Cancelar" onPress={giveUp} kind="plain" />
    </Screen>
  );
}
