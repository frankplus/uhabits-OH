import { describe, expect, it } from '@ohos/hypium';
import { applyHabitView } from '../../../../main/ets/common/HabitView';
import { Habit } from '../../../../main/ets/model/Habit';
import { Entry } from '../../../../main/ets/model/Entry';
import { Settings } from '../../../../main/ets/model/Settings';
import { YES_MANUAL } from '../../../../main/ets/common/HabitMath';

function habit(id: number, name: string, color: number, position: number, archived: boolean = false): Habit {
  const item = new Habit();
  item.id = id;
  item.name = name;
  item.color = color;
  item.position = position;
  item.archived = archived;
  return item;
}

function entry(habitId: number, day: number, value: number): Entry {
  const item = new Entry();
  item.habitId = habitId;
  item.day = day;
  item.value = value;
  return item;
}

export default function habitViewTest() {
  describe('HabitViewTest', () => {
    it('filterHidesArchivedAndCompleted', 0, () => {
      const archived = habit(1, 'Gone', 0, 0, true);
      const open = habit(2, 'Open', 1, 1);
      const done = habit(3, 'Done', 2, 2);
      const entries = [entry(3, 100, YES_MANUAL)];
      const settings = new Settings();

      let view = applyHabitView([archived, open, done], entries, settings, 100);
      expect(view.length).assertEqual(2);
      expect(view[0].id).assertEqual(2);

      settings.showArchived = true;
      view = applyHabitView([archived, open, done], entries, settings, 100);
      expect(view.length).assertEqual(3);

      settings.showArchived = false;
      settings.showCompleted = false;
      view = applyHabitView([archived, open, done], entries, settings, 100);
      expect(view.length).assertEqual(1);
      expect(view[0].id).assertEqual(2);
    })

    it('ordersByNameColorScoreAndStatus', 0, () => {
      const zebra = habit(1, 'Zebra', 15, 0);
      const aardvark = habit(2, 'Aardvark', 2, 1);
      const entries = [entry(1, 100, YES_MANUAL)];
      const settings = new Settings();

      settings.sortOrder = 'name';
      settings.sortAscending = true;
      let view = applyHabitView([zebra, aardvark], entries, settings, 100);
      expect(view[0].name).assertEqual('Aardvark');
      settings.sortAscending = false;
      view = applyHabitView([zebra, aardvark], entries, settings, 100);
      expect(view[0].name).assertEqual('Zebra');

      settings.sortOrder = 'color';
      settings.sortAscending = true;
      view = applyHabitView([zebra, aardvark], entries, settings, 100);
      expect(view[0].id).assertEqual(2);

      settings.sortOrder = 'score';
      settings.sortAscending = false;
      view = applyHabitView([zebra, aardvark], entries, settings, 100);
      expect(view[0].id).assertEqual(1);

      settings.sortOrder = 'status';
      settings.sortAscending = true;
      view = applyHabitView([zebra, aardvark], entries, settings, 100);
      expect(view[0].id).assertEqual(2);
    })

    it('manualOrderFollowsPositionBothWays', 0, () => {
      const one = habit(1, 'One', 0, 0);
      const two = habit(2, 'Two', 1, 1);
      const settings = new Settings();
      let view = applyHabitView([one, two], [], settings, 100);
      expect(view[0].id).assertEqual(1);
      settings.sortAscending = false;
      view = applyHabitView([one, two], [], settings, 100);
      expect(view[0].id).assertEqual(2);
    })
  })
}
