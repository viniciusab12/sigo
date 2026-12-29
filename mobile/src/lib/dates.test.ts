import { formatMinutes, formatTime, todayLabel } from './dates';

test('o dia segue o fuso do perfil, mesmo perto da meia-noite', () => {
  const instant = new Date('2027-01-01T02:30:00Z');
  expect(todayLabel('America/Sao_Paulo', instant)).toBe('Quinta-feira, 31 de dezembro');
  expect(todayLabel('Europe/Lisbon', instant)).toBe('Sexta-feira, 1 de janeiro');
});

test('durações e horários', () => {
  expect([0, 45, 60, 90, 125, 180].map(formatMinutes)).toEqual(['0 min', '45 min', '1h', '1h30', '2h05', '3h']);
  expect(formatTime('23:00:00')).toBe('23:00');
});
