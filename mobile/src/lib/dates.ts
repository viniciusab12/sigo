/** Dia de hoje por extenso no fuso do perfil, e não no do aparelho. */
export function todayLabel(timezone: string, now = new Date()): string {
  const text = new Intl.DateTimeFormat('pt-BR', {
    timeZone: timezone,
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  }).format(now);
  return text.charAt(0).toUpperCase() + text.slice(1);
}

/** 90 → "1h30"; 45 → "45 min"; 180 → "3h". */
export function formatMinutes(total: number): string {
  const hours = Math.floor(total / 60);
  const minutes = total % 60;
  if (!hours) return `${minutes} min`;
  return minutes ? `${hours}h${String(minutes).padStart(2, '0')}` : `${hours}h`;
}

/** "23:00:00" → "23:00" */
export const formatTime = (time: string) => time.slice(0, 5);
