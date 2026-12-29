import { useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';

import { Button, Loading, Screen, Txt } from '@/components/ui';
import { signOut } from '@/features/auth/actions';
import { useSession } from '@/features/auth/session';
import { api, type Profile } from '@/lib/api';
import { formatMinutes, formatTime, todayLabel } from '@/lib/dates';
import { space, useColors } from '@/theme';

const SLOW_MS = 5_000;

/** Verdadeiro quando a espera passa de 5 segundos: o servidor gratuito pode estar acordando. */
function useSlow(waiting: boolean): boolean {
  const [slow, setSlow] = useState(false);
  useEffect(() => {
    if (!waiting) return;
    const timer = setTimeout(() => setSlow(true), SLOW_MS);
    return () => {
      clearTimeout(timer);
      setSlow(false);
    };
  }, [waiting]);
  return slow;
}

export function TodayScreen() {
  const { userId } = useSession();
  const profile = useQuery({ queryKey: ['profile', userId], queryFn: api.profile, enabled: !!userId });
  const slow = useSlow(profile.isFetching && !profile.data);

  return (
    <Screen>
      <View style={styles.header}>
        <Txt variant="title">Hoje</Txt>
        {profile.data ? <Txt variant="muted">{todayLabel(profile.data.timezone)}</Txt> : null}
      </View>

      {profile.data ? (
        <Content profile={profile.data} />
      ) : profile.isFetching ? (
        <Loading message={slow ? 'O servidor está iniciando. Pode levar cerca de um minuto.' : undefined} />
      ) : (
        <View style={styles.block}>
          <Txt variant="error">{profile.error?.message ?? 'Sem conexão.'}</Txt>
          <Button title="Tentar novamente" onPress={() => profile.refetch()} />
        </View>
      )}

      <View style={styles.footer}>
        <Button title="Sair" onPress={signOut} kind="plain" />
      </View>
    </Screen>
  );
}

function Content({ profile }: { profile: Profile }) {
  return (
    <>
      <View style={styles.block}>
        <Txt variant="heading">Nada planejado</Txt>
        <Txt variant="muted">Sua agenda e suas tarefas vão aparecer aqui quando esses módulos ficarem prontos.</Txt>
      </View>
      <View style={styles.block}>
        <Txt variant="heading">Suas preferências</Txt>
        <Row label="Sono" value={`${formatTime(profile.sleep_start)} às ${formatTime(profile.sleep_end)}`} />
        <Row label="Limite por dia" value={formatMinutes(profile.daily_limit_minutes)} />
        <Row
          label="Blocos"
          value={`${formatMinutes(profile.block_min_minutes)} a ${formatMinutes(profile.block_max_minutes)}`}
        />
        <Row label="Intervalo" value={formatMinutes(profile.gap_minutes)} />
      </View>
    </>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  const colors = useColors();
  return (
    <View style={[styles.row, { borderColor: colors.border }]}>
      <Txt variant="muted">{label}</Txt>
      <Txt>{value}</Txt>
    </View>
  );
}

const styles = StyleSheet.create({
  header: { gap: space.xs },
  block: { gap: space.sm, marginTop: space.md },
  row: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    justifyContent: 'space-between',
    columnGap: space.md,
    paddingVertical: space.sm,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  footer: { marginTop: 'auto', paddingTop: space.lg },
});
