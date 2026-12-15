import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { afterEach, beforeAll, describe, expect, it } from '@ohos/hypium';
import { Settings } from '../../../../main/ets/model/Settings';
import { SettingsStore } from '../../../../main/ets/model/SettingsStore';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

async function reset(context: common.Context): Promise<void> {
  const store = new SettingsStore();
  await store.init(context);
  await store.save(new Settings());
}

export default function settingsStoreTest() {
  let context: common.Context;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
  })

  describe('SettingsStoreTest', () => {
    afterEach(async () => {
      await reset(context);
    })
    it('saveRecreateAndLoadEveryField', 0, async () => {
      const first = new SettingsStore();
      await first.init(context);
      const settings = new Settings();
      settings.shortToggle = true;
      settings.skipEnabled = true;
      settings.unknownEnabled = true;
      settings.reverseOrder = true;
      settings.firstWeekday = 6;
      settings.midnightDelayHours = 3;
      settings.pureBlack = true;
      settings.theme = 'dark';
      settings.disableAnimation = true;
      settings.showArchived = true;
      settings.showCompleted = false;
      settings.sortOrder = 'score';
      settings.sortAscending = false;
      settings.scoreInterval = 2;
      settings.historyBoolInterval = 3;
      settings.historyNumInterval = 4;
      await first.save(settings);

      const recreated = new SettingsStore();
      await recreated.init(context);
      const loaded = await recreated.get();
      expect(loaded.shortToggle).assertTrue();
      expect(loaded.skipEnabled).assertTrue();
      expect(loaded.unknownEnabled).assertTrue();
      expect(loaded.reverseOrder).assertTrue();
      expect(loaded.firstWeekday).assertEqual(6);
      expect(loaded.midnightDelayHours).assertEqual(3);
      expect(loaded.pureBlack).assertTrue();
      expect(loaded.theme).assertEqual('dark');
      expect(loaded.disableAnimation).assertTrue();
      expect(loaded.showArchived).assertTrue();
      expect(loaded.showCompleted).assertFalse();
      expect(loaded.sortOrder).assertEqual('score');
      expect(loaded.sortAscending).assertFalse();
      expect(loaded.scoreInterval).assertEqual(2);
      expect(loaded.historyBoolInterval).assertEqual(3);
      expect(loaded.historyNumInterval).assertEqual(4);
    })

    it('singleSettersWriteOnlyTheirField', 0, async () => {
      const store = new SettingsStore();
      await store.init(context);
      const defaults = new Settings();
      await store.save(defaults);
      await store.setSortOrder('color', false);
      await store.setScoreInterval(3);
      await store.setHistoryInterval(1, 4);
      await store.setHistoryInterval(0, 2);
      const loaded = await store.get();
      expect(loaded.sortOrder).assertEqual('color');
      expect(loaded.sortAscending).assertFalse();
      expect(loaded.scoreInterval).assertEqual(3);
      expect(loaded.historyNumInterval).assertEqual(4);
      expect(loaded.historyBoolInterval).assertEqual(2);
      expect(loaded.shortToggle).assertFalse();
      expect(loaded.theme).assertEqual('light');
    })
  })
}
