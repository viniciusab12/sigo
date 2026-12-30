import type { ReactNode } from 'react';
import {
  ActivityIndicator,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  type TextInputProps,
  type TextProps,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { space, textSize, useColors } from '@/theme';

export function Screen({ children, centered }: { children: ReactNode; centered?: boolean }) {
  const colors = useColors();
  return (
    <SafeAreaView style={[styles.fill, { backgroundColor: colors.background }]}>
      <ScrollView
        automaticallyAdjustKeyboardInsets
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={[styles.content, centered && styles.centered]}
      >
        {children}
      </ScrollView>
    </SafeAreaView>
  );
}

type Variant = 'title' | 'heading' | 'body' | 'muted' | 'error';

export function Txt({ variant = 'body', style, ...props }: TextProps & { variant?: Variant }) {
  const colors = useColors();
  const color = { title: colors.text, heading: colors.text, body: colors.text, muted: colors.muted, error: colors.danger };
  const isHeader = variant === 'title' || variant === 'heading';
  return (
    <Text
      accessibilityRole={isHeader ? 'header' : undefined}
      style={[styles[variant], { color: color[variant] }, style]}
      {...props}
    />
  );
}

export function Field({ label, ...props }: TextInputProps & { label: string }) {
  const colors = useColors();
  return (
    <View style={styles.field}>
      <Text style={[styles.label, { color: colors.text }]}>{label}</Text>
      <TextInput
        accessibilityLabel={label}
        placeholderTextColor={colors.muted}
        style={[styles.input, { color: colors.text, backgroundColor: colors.surface, borderColor: colors.fieldBorder }]}
        {...props}
      />
    </View>
  );
}

type ButtonProps = { title: string; onPress: () => void; busy?: boolean; kind?: 'primary' | 'plain' };

export function Button({ title, onPress, busy = false, kind = 'primary' }: ButtonProps) {
  const colors = useColors();
  const primary = kind === 'primary';
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={title}
      accessibilityState={{ disabled: busy, busy }}
      disabled={busy}
      onPress={onPress}
      style={({ pressed }) => [
        styles.button,
        primary && { backgroundColor: colors.accent },
        (pressed || busy) && styles.dimmed,
      ]}
    >
      {busy ? (
        <ActivityIndicator color={primary ? colors.onAccent : colors.accent} />
      ) : (
        <Text style={[styles.buttonText, { color: primary ? colors.onAccent : colors.accent }]}>{title}</Text>
      )}
    </Pressable>
  );
}

export function Loading({ message }: { message?: string }) {
  const colors = useColors();
  return (
    <View style={styles.loading} accessibilityLiveRegion="polite">
      <ActivityIndicator accessibilityLabel="Carregando" color={colors.accent} />
      {message ? <Txt variant="muted">{message}</Txt> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  fill: { flex: 1 },
  content: { flexGrow: 1, width: '100%', maxWidth: 560, alignSelf: 'center', padding: space.lg, gap: space.md },
  centered: { justifyContent: 'center' },
  title: { fontSize: textSize(30), fontWeight: '700', letterSpacing: -0.4 },
  heading: { fontSize: textSize(18), fontWeight: '600' },
  body: { fontSize: textSize(16), lineHeight: textSize(23) },
  muted: { fontSize: textSize(15), lineHeight: textSize(21) },
  error: { fontSize: textSize(15), lineHeight: textSize(21), fontWeight: '500' },
  field: { gap: space.xs },
  label: { fontSize: textSize(15), fontWeight: '500' },
  // Nunca menos de 16 px: abaixo disso, o Safari do iPhone amplia a página ao tocar no campo.
  input: {
    fontSize: Platform.OS === 'web' ? ('max(16px, 1rem)' as unknown as number) : 16,
    minHeight: 48,
    borderWidth: 1,
    borderRadius: 10,
    paddingHorizontal: space.md,
  },
  button: { minHeight: 48, borderRadius: 10, alignItems: 'center', justifyContent: 'center', paddingHorizontal: space.md },
  buttonText: { fontSize: textSize(16), fontWeight: '600' },
  dimmed: { opacity: 0.6 },
  loading: { alignItems: 'center', gap: space.md, paddingVertical: space.xl },
});
