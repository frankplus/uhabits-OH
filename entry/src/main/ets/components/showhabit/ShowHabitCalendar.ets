// The calendar grid, its daily notes, the best streaks and the weekday frequency of one habit.
import { Habit } from '../../model/Habit';
import { Entry } from '../../model/Entry';
import {
  bestStreaks,
  computedEntries,
  entryNotesAt,
  entryValueAt,
  StreakData,
  SKIP,
  UNKNOWN,
  YES_AUTO,
  YES_MANUAL
} from '../../common/HabitMath';
import { addDays, shortWeekday, today, weekdayOf } from '../../common/DateUtils';
import { shortDate } from './ShowHabitData';

/** One square of the calendar grid: the day it stands for and the state the original draws for it. */
export class CalendarCell {
  day: number = 0;
  state: string = '';
  hasNote: boolean = false;
}

export class CalendarWeek {
  cells: CalendarCell[] = [];
}

export class CalendarData {
  weeks: CalendarWeek[] = [];
  weekStart: number = 0;
}

function stateOf(habit: Habit, computed: Entry[], day: number): string {
  const value = entryValueAt(computed, day);
  if (habit.type === 1) {
    if (value === UNKNOWN) {
      return 'unknown';
    }
    if (value === SKIP) {
      return 'skip';
    }
    const done = habit.targetType === 0 ? value / 1000.0 >= habit.targetValue :
      value / 1000.0 <= habit.targetValue;
    return done ? 'marked' : 'off';
  }
  if (value === YES_MANUAL) {
    return 'marked';
  }
  if (value === YES_AUTO) {
    return 'auto';
  }
  if (value === SKIP) {
    return 'skip';
  }
  if (value === UNKNOWN) {
    return 'unknown';
  }
  return 'off';
}

/** The weeks of the habit's history, Monday first, ending with today's week (at most six weeks). */
export function buildCalendar(habit: Habit, entries: Entry[]): CalendarData {
  const data = new CalendarData();
  const computed = computedEntries(habit, entries);
  const todayDay = today();
  const oldest = computed.length === 0 ? todayDay : computed[computed.length - 1].day;
  const startDay = Math.max(oldest, addDays(todayDay, -34));
  const weekStart = addDays(todayDay, -weekdayOf(todayDay));
  const firstWeek = addDays(startDay, -weekdayOf(startDay));
  const weekCount = Math.min(6, Math.floor((todayDay - firstWeek) / 7) + 1);
  data.weekStart = weekStart;
  for (let weekIndex = 0; weekIndex < weekCount; weekIndex++) {
    const week = new CalendarWeek();
    for (let dayIndex = 0; dayIndex < 7; dayIndex++) {
      const cell = new CalendarCell();
      const day = addDays(firstWeek, weekIndex * 7 + dayIndex);
      if (day >= oldest && day <= todayDay) {
        cell.day = day;
        cell.state = stateOf(habit, computed, day);
        cell.hasNote = entryNotesAt(computed, day).length > 0;
      }
      week.cells.push(cell);
    }
    data.weeks.push(week);
  }
  return data;
}

/** The days that carry a note, newest first; the newest one is the one the screen shows by id. */
export class CalendarNote {
  day: number = 0;
  title: string = '';
  note: string = '';
  noteId: string = '';
}

export function buildNotes(habit: Habit, entries: Entry[]): CalendarNote[] {
  const notes: CalendarNote[] = [];
  const computed = computedEntries(habit, entries);
  let assigned = false;
  computed.forEach((entry: Entry) => {
    if (entry.notes.length > 0 && notes.length < 10) {
      const note = new CalendarNote();
      note.day = entry.day;
      note.title = shortDate(entry.day);
      note.note = entry.notes;
      if (!assigned) {
        note.noteId = 'history_note';
        assigned = true;
      }
      notes.push(note);
    }
  });
  return notes;
}

export class StreakRow {
  label: string = '';
  days: number = 0;
  ratio: number = 0;
}

export function buildStreaks(habit: Habit, entries: Entry[]): StreakRow[] {
  const rows: StreakRow[] = [];
  const computed = computedEntries(habit, entries);
  if (computed.length === 0) {
    return rows;
  }
  const todayDay = today();
  const streaks = bestStreaks(habit, entries, computed[computed.length - 1].day, todayDay, 10);
  let max = 1;
  streaks.forEach((streak: StreakData) => {
    max = Math.max(max, streak.length);
  });
  streaks.forEach((streak: StreakData) => {
    const row = new StreakRow();
    row.label = `${shortDate(streak.begin)} – ${shortDate(streak.end)}`;
    row.days = streak.length;
    row.ratio = streak.length / max;
    rows.push(row);
  });
  return rows;
}

export class FrequencyRow {
  label: ResourceStr = '';
  count: string = '0';
  ratio: number = 0;
}

export function buildFrequency(habit: Habit, entries: Entry[]): FrequencyRow[] {
  const counts: number[] = [0, 0, 0, 0, 0, 0, 0];
  const computed = computedEntries(habit, entries);
  computed.forEach((entry: Entry) => {
    let done = false;
    if (habit.type === 1) {
      if (entry.value !== UNKNOWN && entry.value !== SKIP) {
        done = habit.targetType === 0 ? entry.value / 1000.0 >= habit.targetValue :
          entry.value / 1000.0 <= habit.targetValue;
      }
    } else {
      done = entry.value === YES_MANUAL || entry.value === YES_AUTO;
    }
    if (done) {
      counts[weekdayOf(entry.day)]++;
    }
  });
  let max = 1;
  counts.forEach((count: number) => {
    max = Math.max(max, count);
  });
  const todayDay = today();
  const monday = addDays(todayDay, -weekdayOf(todayDay));
  const rows: FrequencyRow[] = [];
  for (let index = 0; index < 7; index++) {
    const row = new FrequencyRow();
    row.label = shortWeekday(addDays(monday, index));
    row.count = `${counts[index]}`;
    row.ratio = counts[index] / max;
    rows.push(row);
  }
  return rows;
}