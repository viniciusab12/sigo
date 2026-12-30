import { Platform, useColorScheme } from 'react-native';

export const light = {
  background: '#F6F5F1',
  surface: '#FFFFFF',
  text: '#1C2321',
  muted: '#5A6662',
  border: '#D9D8D0', // linhas que só separam
  fieldBorder: '#7F8883', // contorno do campo: precisa ser visto para a pessoa saber onde tocar
  accent: '#0B6B57',
  onAccent: '#FFFFFF',
  danger: '#A32A20',
};

export const dark: typeof light = {
  background: '#121715',
  surface: '#1B2220',
  text: '#ECEFEA',
  muted: '#A3AEA9',
  border: '#33403B',
  fieldBorder: '#6E7F78',
  accent: '#6FD3B5',
  onAccent: '#0C1F19',
  danger: '#FF9C8F',
};

export type Colors = typeof light;

export const space = { xs: 4, sm: 8, md: 16, lg: 24, xl: 40 } as const;

/**
 * Tamanho de texto que acompanha a fonte escolhida no aparelho (RNF-11).
 * O app nativo já faz isso sozinho. Na web, a medida precisa ser relativa: ver public/index.html.
 */
export const textSize = (size: number): number =>
  Platform.OS === 'web' ? (`${size / 16}rem` as unknown as number) : size;

/** Cores conforme o tema do aparelho (GER-1). */
export const useColors = (): Colors => (useColorScheme() === 'dark' ? dark : light);
