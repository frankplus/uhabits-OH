// The list's view of the habits: the filter and the five sort orders the overflow menu sets, applied to the
// habits the store returned. Pure, so it can be unit-tested and reused.
import { Entry } from '../model/Entry';
import { Habit } from '../model/Habit';
import { Settings } from '../model/Settings';
import { AppColors } from '../theme/Theme';
import { isCompletedToday, scoreToday } from './HabitMath';

/** The label of a sort order, as the overflow menu shows it. */
export function sortLabelOf(order: string): Resource {
  switch (order) {
    case 'name': return $r('app.string.by_name');
    case 'color': return $r('app.string.by_color');
    case 'score': return $r('app.string.by_score');
    case 'status': return $r('app.string.by_status');
    default: return $r('app.string.manually');
  }
}

/** The page's background: pure black in the dark theme when the user asked for it, the theme's own colour otherwise. */
export function listBackground(settings: Settings): Resource {
  if (settings.theme === 'dark') {
    // The system's dark background is already pure black, so the dark theme takes the original's dark grey and
    // "use pure black in dark theme" is what turns it black.
    return settings.pureBlack ? $r('app.color.HabitList_pure_black') : $r('app.color.HabitList_dark_background');
  }
  return AppColors.background;
}

/** One habit's entries out of the page's loaded set. */
export function entriesFor(entries: Entry[], habitId: number): Entry[] {
  return entries.filter((entry: Entry) => entry.habitId === habitId);
}

/** The habit the page is acting on, or null. */
export function habitById(habits: Habit[], id: number): Habit | null {
  return habits.find((habit: Habit) => habit.id === id) ?? null;
}

/** The list row's key: every value the row shows, so a changed row is rebuilt. */
export function habitRowKey(habit: Habit, entries: Entry[], selected: number[]): string {
  const values = entriesFor(entries, habit.id)
    .map((entry: Entry) => `${entry.day}:${entry.value}:${entry.notes}`).join('|');
  return `${habit.id}_${habit.name}_${habit.color}_${habit.type}_${habit.unit}_${habit.archived}_${selected.includes(habit.id)}_${values}`;
}

/** The habits the list shows: the filter drops what the user hid, then the sort orders the rest. */
export function applyHabitView(all: Habit[], entries: Entry[], settings: Settings, today: number): Habit[] {
  const own = (habit: Habit): Entry[] => entries.filter((entry: Entry) => entry.habitId === habit.id);
  const visible = all.filter((habit: Habit) => {
    if (!settings.showArchived && habit.archived) {
      return false;
    }
    if (!settings.showCompleted && isCompletedToday(habit, own(habit), today)) {
      return false;
    }
    return true;
  });
  visible.sort((a: Habit, b: Habit) => {
    let order = 0;
    if (settings.sortOrder === 'name') {
      order = a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
    } else if (settings.sortOrder === 'color') {
      order = a.color - b.color;
    } else if (settings.sortOrder === 'score') {
      const left = scoreToday(a, own(a), today);
      const right = scoreToday(b, own(b), today);
      order = left < right ? -1 : (left > right ? 1 : 0);
    } else if (settings.sortOrder === 'status') {
      order = (isCompletedToday(a, own(a), today) ? 1 : 0) - (isCompletedToday(b, own(b), today) ? 1 : 0);
    } else {
      order = a.position - b.position;
    }
    if (order === 0) {
      order = a.position - b.position;
    }
    return settings.sortAscending ? order : -order;
  });
  return visible;
}
