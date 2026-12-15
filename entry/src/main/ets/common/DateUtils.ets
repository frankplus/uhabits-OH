const DAY_MS = 86400000;

/** A civil day as days since 1970-01-01, calculated from local calendar fields. */
export function dayFromDate(date: Date): number {
  return Math.floor(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / DAY_MS);
}

export function today(): number {
  return dayFromDate(new Date());
}

export function dayFromParts(year: number, monthZeroBased: number, dayOfMonth: number): number {
  return Math.floor(Date.UTC(year, monthZeroBased, dayOfMonth) / DAY_MS);
}

export function dateFromDay(day: number): Date {
  return new Date(day * DAY_MS);
}

export function addDays(day: number, amount: number): number {
  return day + amount;
}

export function daysBetween(from: number, to: number): number {
  return to - from;
}

export function yearOf(day: number): number {
  return dateFromDay(day).getUTCFullYear();
}

export function monthOf(day: number): number {
  return dateFromDay(day).getUTCMonth();
}

export function dateOf(day: number): number {
  return dateFromDay(day).getUTCDate();
}

/** Monday=0 ... Sunday=6, independent of device locale. */
export function weekdayOf(day: number): number {
  return (dateFromDay(day).getUTCDay() + 6) % 7;
}

export function monthLength(day: number): number {
  return new Date(Date.UTC(yearOf(day), monthOf(day) + 1, 0)).getUTCDate();
}

export function truncateMonth(day: number): number {
  return dayFromParts(yearOf(day), monthOf(day), 1);
}

export function truncateQuarter(day: number): number {
  return dayFromParts(yearOf(day), Math.floor(monthOf(day) / 3) * 3, 1);
}

export function truncateYear(day: number): number {
  return dayFromParts(yearOf(day), 0, 1);
}

export function truncateWeek(day: number, firstWeekday: number): number {
  const shift = (weekdayOf(day) - firstWeekday + 7) % 7;
  return day - shift;
}

export function shortWeekday(day: number): Resource {
  switch (weekdayOf(day)) {
    case 0: return $r('app.string.weekday_mon');
    case 1: return $r('app.string.weekday_tue');
    case 2: return $r('app.string.weekday_wed');
    case 3: return $r('app.string.weekday_thu');
    case 4: return $r('app.string.weekday_fri');
    case 5: return $r('app.string.weekday_sat');
    default: return $r('app.string.weekday_sun');
  }
}

export function shortMonth(day: number): Resource {
  switch (monthOf(day)) {
    case 0: return $r('app.string.month_jan');
    case 1: return $r('app.string.month_feb');
    case 2: return $r('app.string.month_mar');
    case 3: return $r('app.string.month_apr');
    case 4: return $r('app.string.month_may');
    case 5: return $r('app.string.month_jun');
    case 6: return $r('app.string.month_jul');
    case 7: return $r('app.string.month_aug');
    case 8: return $r('app.string.month_sep');
    case 9: return $r('app.string.month_oct');
    case 10: return $r('app.string.month_nov');
    default: return $r('app.string.month_dec');
  }
}
