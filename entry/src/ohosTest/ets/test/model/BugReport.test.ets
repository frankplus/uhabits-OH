import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { afterEach, beforeAll, describe, expect, it } from '@ohos/hypium';
import { HabitStore } from '../../../../main/ets/model/HabitStore';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

function removeTree(path: string): void {
  try {
    if (!fileIo.accessSync(path)) {
      return;
    }
    if (!fileIo.statSync(path).isDirectory()) {
      fileIo.unlinkSync(path);
      return;
    }
    const names = fileIo.listFileSync(path);
    for (let i = 0; i < names.length; i++) {
      removeTree(`${path}/${names[i]}`);
    }
    fileIo.rmdirSync(path);
  } catch (err) {
    throw err as Error;
  }
}

export default function bugReportTest() {
  let context: common.Context;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
  })

  afterEach(() => {
    removeTree(`${context.filesDir}/Logs`);
  })

  describe('BugReportTest', () => {
    it('writesTheReportWithTheOriginalHeaderAndLabels', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const report = await store.generateBugReport();
      expect(report.indexOf('---------- BUG REPORT BEGINS ----------') >= 0).assertTrue();
      expect(report.indexOf('---------- BUG REPORT ENDS ------------') >= 0).assertTrue();
      expect(report.indexOf('App Version Name: 1.0.0') >= 0).assertTrue();
      expect(report.indexOf('App Version Code: ') >= 0).assertTrue();
      expect(report.indexOf('OS Version: ') >= 0).assertTrue();
      expect(report.indexOf('OS API Level: ') >= 0).assertTrue();
      expect(report.indexOf('Device: ') >= 0).assertTrue();
      expect(report.indexOf('Model (Product): ') >= 0).assertTrue();
      expect(report.indexOf('Manufacturer: ') >= 0).assertTrue();
      expect(report.indexOf('Other tags: ') >= 0).assertTrue();
      expect(report.indexOf('Screen Width: ') >= 0).assertTrue();
      expect(report.indexOf('Screen Height: ') >= 0).assertTrue();
      expect(report.indexOf('External storage state: ') >= 0).assertTrue();
      expect(report.indexOf('Note: a normal app cannot read logcat on OpenHarmony') >= 0).assertTrue();
    })

    it('writesTheReportUnderTheLogsFolder', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      await store.generateBugReport();
      const files = fileIo.listFileSync(`${context.filesDir}/Logs`);
      let found = false;
      for (let i = 0; i < files.length; i++) {
        if (files[i].startsWith('Log ') && files[i].endsWith('.txt')) {
          found = true;
        }
      }
      expect(found).assertTrue();
    })
  })
}
