// The app's external links, verbatim from the original (IntentFactory.kt and preferences.xml), and the one
// way the app opens them: hilog first (the flows read the exact URL from the log, before the app leaves the
// foreground), then an ACTION_VIEW want to whatever app handles it.
import { common, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0001;
const TAG = 'Links';

export class Links {
  static readonly FAQ = 'http://loophabits.org/faq.html';
  static readonly FEEDBACK = 'mailto:dev@loophabits.org?subject=Feedback%20about%20Loop%20Habit%20Tracker';
  static readonly TRANSLATE = 'http://translate.loophabits.org/';
  static readonly SOURCE = 'https://github.com/iSoron/uhabits';
  static readonly PRIVACY = 'http://loophabits.org/privacy';
  static readonly CONTRIBUTORS = 'https://github.com/iSoron/uhabits/graphs/contributors';
  // The rate target: the Play client (market://details?id=org.isoron.uhabits) does not exist on OpenHarmony,
  // so the row opens the project website instead (an AppGallery listing once the port is published).
  static readonly RATE = 'https://loophabits.org/';
  static readonly BUG_REPORT = 'mailto:dev@loophabits.org?subject=Bug%20Report%20-%20Loop%20Habit%20Tracker';
  static readonly DEVELOPER = 'dev@loophabits.org';

  /** Log the exact link and hand it to the system; the app stays where it is (the browser/mail app opens over it). */
  static open(context: common.UIAbilityContext, link: string): void {
    hilog.info(DOMAIN, TAG, 'Opening external link: %{public}s', link);
    const want: Want = { action: 'ohos.want.action.viewData', uri: link };
    context.startAbility(want).catch((err: Error) => {
      hilog.error(DOMAIN, TAG, 'open failed: %{public}s', JSON.stringify(err));
    });
  }
}
