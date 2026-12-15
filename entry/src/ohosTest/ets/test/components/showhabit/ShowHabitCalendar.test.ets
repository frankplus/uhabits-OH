// Focused tests for the habit-detail calendar: the complete five-week grid, the marked / automatic / unmarked /
// skip / unknown squares, their note indicators, and the newest-first notes list. Days are offsets from the
// shared today() so the expectations hold on any device date and in any locale.
import { describe, expect, it } from '@ohos/hypium';
import { Entry } from '../../../../../main/ets/model/Entry';
import { Habit } from '../../../../../main/ets/model/Habit';
import {
  buildCalendar,
  buildFrequency,
  buildNotes,
  CalendarCell,
  CalendarData
} from '../../../../../main/ets/components/showhabit/ShowHabitCalendar';
import { NO, SKIP, YES_MANUAL } from '../../../../../main/ets/common/HabitMath';
import { dayFromParts, today, weekdayOf } from '../../../../../main/ets/common/DateUtils';
import { shortDate } from '../../../../../main/ets/components/showhabit/ShowHabitData';

function entry(day: number, value: number, notes: string = ''): Entry {
  const result = new Entry();
  result.day = day;
  result.value = value;
  result.notes = notes;
  return result;
}

function habit(type: number = 0): Habit {
  const result = new Habit();
  result.type = type;
  if (type === 1) {
    result.targetValue = 5;
    result.targetType = 0;
    result.unit = 'km';
  }
  return result;
}

function cellFor(calendar: CalendarData, day: number): CalendarCell | null {
  for (let weekIndex = 0; weekIndex < calendar.weeks.length; weekIndex++) {
    const cells = calendar.weeks[weekIndex].cells;
    for (let dayIndex = 0; dayIndex < cells.length; dayIndex++) {
      if (cells[dayIndex].day === day) {
        return cells[dayIndex];
      }
    }
  }
  return null;
}

function stateFor(calendar: CalendarData, day: number): string {
  const cell = cellFor(calendar, day);
  return cell === null ? 'missing' : cell.state;
}

export default function showHabitCalendarTest() {
  describe('ShowHabitCalendarTest', () => {
    it('booleanCalendarDrawsEverySquareState', 0, () => {
      const current = today();
      const entries = [
        entry(current, YES_MANUAL, 'Park run'),
        entry(current - 1, NO),
        entry(current - 2, SKIP, 'Skipped day'),
        entry(current - 4, YES_MANUAL)
      ];
      const calendar = buildCalendar(habit(), entries);
      expect(calendar.weeks.length).assertEqual(5);
      for (let weekIndex = 0; weekIndex < calendar.weeks.length; weekIndex++) {
        expect(calendar.weeks[weekIndex].cells.length).assertEqual(7);
      }
      expect(stateFor(calendar, current)).assertEqual('marked');
      expect(stateFor(calendar, current - 1)).assertEqual('off');
      expect(stateFor(calendar, current - 2)).assertEqual('skip');
      expect(stateFor(calendar, current - 3)).assertEqual('unknown');
      expect(stateFor(calendar, current - 4)).assertEqual('marked');
    })

    it('calendarMarksTheDaysThatCarryANote', 0, () => {
      const current = today();
      const entries = [
        entry(current, YES_MANUAL, 'Park run'),
        entry(current - 2, SKIP, 'Skipped day')
      ];
      const calendar = buildCalendar(habit(), entries);
      const noted = cellFor(calendar, current);
      expect(noted === null).assertFalse();
      if (noted !== null) {
        expect(noted.hasNote).assertTrue();
        expect(noted.state).assertEqual('marked');
      }
      const skipped = cellFor(calendar, current - 2);
      expect(skipped === null).assertFalse();
      if (skipped !== null) {
        expect(skipped.hasNote).assertTrue();
        expect(skipped.state).assertEqual('skip');
      }
      const plain = cellFor(calendar, current - 1);
      expect(plain === null).assertFalse();
      if (plain !== null) {
        expect(plain.hasNote).assertFalse();
      }
    })

    it('calendarShowsACompleteFiveWeekGrid', 0, () => {
      const current = today();
      const calendar = buildCalendar(habit(), []);
      expect(calendar.weeks.length).assertEqual(5);
      for (let weekIndex = 0; weekIndex < calendar.weeks.length; weekIndex++) {
        expect(calendar.weeks[weekIndex].cells.length).assertEqual(7);
      }
      const lastWeek = calendar.weeks[4];
      expect(lastWeek.cells[weekdayOf(current)].day).assertEqual(current);
      for (let dayIndex = weekdayOf(current) + 1; dayIndex < 7; dayIndex++) {
        expect(lastWeek.cells[dayIndex].day).assertEqual(0);
      }
      const todayCell = cellFor(calendar, current);
      expect(todayCell === null).assertFalse();
      if (todayCell !== null) {
        expect(todayCell.state).assertEqual('unknown');
        expect(todayCell.hasNote).assertFalse();
      }
      expect(stateFor(calendar, current - 10)).assertEqual('unknown');
    })

    it('measurableCalendarComparesEachDayWithTheTarget', 0, () => {
      const current = today();
      const entries = [
        entry(current, 5000),
        entry(current - 1, 2000),
        entry(current - 2, SKIP),
        entry(current - 4, 5000)
      ];
      const calendar = buildCalendar(habit(1), entries);
      expect(stateFor(calendar, current)).assertEqual('marked');
      expect(stateFor(calendar, current - 1)).assertEqual('off');
      expect(stateFor(calendar, current - 2)).assertEqual('skip');
      expect(stateFor(calendar, current - 3)).assertEqual('unknown');
      expect(stateFor(calendar, current - 4)).assertEqual('marked');
    })

    it('frequencyWithoutEntriesIsSevenEmptyColumns', 0, () => {
      const rows = buildFrequency(habit(), [], 0);
      expect(rows.length).assertEqual(7);
      for (let index = 0; index < rows.length; index++) {
        expect(rows[index].count).assertEqual('0');
        expect(rows[index].ratio).assertEqual(0);
      }
    })

    it('frequencyCountsFixedDaysOnTheirWeekday', 0, () => {
      const first = dayFromParts(2026, 11, 15);
      const second = dayFromParts(2026, 11, 22);
      const rows = buildFrequency(habit(), [entry(first, YES_MANUAL), entry(second, YES_MANUAL)], 0);
      expect(rows.length).assertEqual(7);
      const expected = weekdayOf(first);
      for (let index = 0; index < rows.length; index++) {
        if (index === expected) {
          expect(rows[index].count).assertEqual('2');
          expect(rows[index].ratio).assertEqual(1);
        } else {
          expect(rows[index].count).assertEqual('0');
          expect(rows[index].ratio).assertEqual(0);
        }
      }
    })

    it('frequencyStartsAtTheChosenFirstWeekday', 0, () => {
      // 2026-12-15 is a Tuesday: one column in a Monday-first week, two in a Sunday-first one.
      const day = dayFromParts(2026, 11, 15);
      const mondayFirst = buildFrequency(habit(), [entry(day, YES_MANUAL)], 0);
      expect(mondayFirst[1].count).assertEqual('1');
      expect(mondayFirst[0].count).assertEqual('0');
      const sundayFirst = buildFrequency(habit(), [entry(day, YES_MANUAL)], 6);
      expect(sundayFirst[2].count).assertEqual('1');
      expect(sundayFirst[0].count).assertEqual('0');
    })

    it('notesListIsNewestFirstAndOnlyNewestHasTheScreenId', 0, () => {
      const current = today();
      const entries = [
        entry(current, YES_MANUAL, 'Park run'),
        entry(current - 2, SKIP, 'Skipped day')
      ];
      const notes = buildNotes(habit(), entries);
      expect(notes.length).assertEqual(2);
      expect(notes[0].day).assertEqual(current);
      expect(notes[0].title).assertEqual(shortDate(current));
      expect(notes[0].note).assertEqual('Park run');
      expect(notes[0].noteId).assertEqual('history_note');
      expect(notes[1].day).assertEqual(current - 2);
      expect(notes[1].title).assertEqual(shortDate(current - 2));
      expect(notes[1].note).assertEqual('Skipped day');
      expect(notes[1].noteId).assertEqual('');
      expect(buildNotes(habit(), []).length).assertEqual(0);
    })
  })
}