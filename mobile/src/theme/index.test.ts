import { dark, light } from '.';

/** Claridade de uma cor, de 0 a 1, pela fórmula das diretrizes WCAG 2.2. */
function luminance(color: string): number {
  const channel = (start: number) => {
    const value = parseInt(color.slice(start, start + 2), 16) / 255;
    return value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4;
  };
  return 0.2126 * channel(1) + 0.7152 * channel(3) + 0.0722 * channel(5);
}

function contrast(a: string, b: string): number {
  const [x, y] = [luminance(a), luminance(b)] as const;
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

test.each([
  ['claro', light],
  ['escuro', dark],
])('contraste suficiente no tema %s', (_name, c) => {
  const texts: [string, string][] = [
    [c.text, c.background],
    [c.text, c.surface],
    [c.muted, c.background],
    [c.muted, c.surface],
    [c.danger, c.background],
    [c.accent, c.background],
    [c.onAccent, c.accent],
  ];
  for (const [text, behind] of texts) expect(contrast(text, behind)).toBeGreaterThanOrEqual(4.5);
  for (const behind of [c.background, c.surface]) expect(contrast(c.fieldBorder, behind)).toBeGreaterThanOrEqual(3);
});
