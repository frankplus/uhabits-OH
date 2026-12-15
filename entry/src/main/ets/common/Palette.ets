/** Loop's twenty-color palette. Colors are resources so dark mode uses the original lighter variants. */
export function paletteColor(index: number): Resource {
  switch (Math.max(0, Math.min(19, Math.round(index)))) {
    case 0: return $r('app.color.habit_00');
    case 1: return $r('app.color.habit_01');
    case 2: return $r('app.color.habit_02');
    case 3: return $r('app.color.habit_03');
    case 4: return $r('app.color.habit_04');
    case 5: return $r('app.color.habit_05');
    case 6: return $r('app.color.habit_06');
    case 7: return $r('app.color.habit_07');
    case 8: return $r('app.color.habit_08');
    case 9: return $r('app.color.habit_09');
    case 10: return $r('app.color.habit_10');
    case 11: return $r('app.color.habit_11');
    case 12: return $r('app.color.habit_12');
    case 13: return $r('app.color.habit_13');
    case 14: return $r('app.color.habit_14');
    case 15: return $r('app.color.habit_15');
    case 16: return $r('app.color.habit_16');
    case 17: return $r('app.color.habit_17');
    case 18: return $r('app.color.habit_18');
    default: return $r('app.color.habit_19');
  }
}

export function formatNumber(value: number): string {
  if (!Number.isFinite(value)) {
    return '0';
  }
  const rounded = Math.round(value * 1000000) / 1000000;
  return `${rounded}`;
}

export function frequencyText(numerator: number, denominator: number): Resource {
  if (numerator === 1 && (denominator === 30 || denominator === 31)) {
    return $r('app.string.every_month');
  }
  if (denominator === 30 || denominator === 31) {
    return $r('app.string.x_times_per_month', numerator);
  }
  if (numerator === 1 && denominator === 1) {
    return $r('app.string.every_day');
  }
  if (numerator === 1 && denominator === 7) {
    return $r('app.string.every_week');
  }
  if (numerator === 1 && denominator > 1) {
    return $r('app.string.every_x_days', denominator);
  }
  if (denominator === 7) {
    return $r('app.string.x_times_per_week', numerator);
  }
  return $r('app.string.x_times_per_y_days', numerator, denominator);
}
