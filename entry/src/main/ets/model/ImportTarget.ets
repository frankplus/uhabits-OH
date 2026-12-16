// The store operations an importer writes through. HabitStore satisfies it; the importers only need these, so
// they do not import the store itself and no cycle is created.
import { Habit } from './Habit';
import { Entry } from './Entry';

export interface ImportTarget {
  listHabits(): Promise<Habit[]>;
  saveHabit(habit: Habit): Promise<number>;
  listEntries(habitId: number): Promise<Entry[]>;
  setEntry(habitId: number, day: number, value: number, notes: string): Promise<void>;
  repair(): Promise<void>;
}
