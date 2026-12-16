// Screen "About": The app's about page: the Loop icon, the name 'Loop Habit Tracker', the version (the port's versionName, 1.0.0), a Links card (Rate this app, Send feedback to developer, Help translate this app, View source code at GitHub, View privacy policy), the Developers list with 'View all contributors…', and the Translators list. Each link opens the exact URL recorded under externalLinks; the rate row uses the platform alternative.
// Keep the root id 'page_About', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { bundleManager, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space } from '../theme/Theme';
import { AppBar, Snackbar } from '../kit/Kit';
import { Links } from '../common/Links';
import { DeveloperStore } from '../model/DeveloperStore';
import {
  AboutDevelopersCard,
  AboutHeaderCard,
  AboutLinksCard,
  AboutTranslatorsCard
} from '../components/about/AboutCards';

const TAG = 'About';

@ComponentV2
export struct AboutPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  /** The port's own versionName (AppScope/app.json5), read when the screen opens. */
  @Local version: string = '';
  @Local versionTaps: number = 0;
  @Local errorShown: boolean = false;

  /** The original's easter egg: five taps on the version row unlock developer mode. */
  private countVersionTap(): void {
    this.versionTaps++;
    if (this.versionTaps >= 5) {
      this.versionTaps = 0;
      this.unlockDeveloper();
    }
  }

  private async unlockDeveloper(): Promise<void> {
    this.errorShown = false;
    try {
      await DeveloperStore.getInstance().unlock();
    } catch (err) {
      hilog.error(0x0001, TAG, 'developer unlock failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  aboutToAppear(): void {
    this.version = this.readVersion();
    hilog.info(0x0001, TAG, 'About links: rate=%{public}s; feedback=%{public}s; translate=%{public}s; source=%{public}s; privacy=%{public}s; contributors=%{public}s', Links.RATE, Links.FEEDBACK, Links.TRANSLATE, Links.SOURCE, Links.PRIVACY, Links.CONTRIBUTORS);
  }

  /** The versionName the port was built with; the row shows it as the original's "Version %s". */
  private readVersion(): string {
    try {
      return bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).versionName;
    } catch (err) {
      hilog.error(0x0001, TAG, 'version read failed: %{public}s', JSON.stringify(err));
      return '1.0.0';
    }
  }

  /** Every link row goes through Links.open, which logs the exact URL and hands it to the system. */
  private openLink(url: string): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    Links.open(context, url);
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_About'),
            onBack: () => {
              this.pathStack.pop();
            }
          })
          Scroll() {
            Column({ space: Space.l }) {
              AboutHeaderCard({ version: this.version, onVersionTap: () => { this.countVersionTap(); } })
              AboutLinksCard({
                onOpen: (url: string) => {
                  this.openLink(url);
                }
              })
              AboutDevelopersCard({
                onOpen: (url: string) => {
                  this.openLink(url);
                }
              })
              AboutTranslatorsCard()
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(Space.l)
          }
          .width('100%')
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Auto)
          .id('about_list')
        }
        .width('100%')
        .height('100%')
        if (this.errorShown) {
          Snackbar({ message: $r('app.string.could_not_save'), eid: 'about_error', lifted: false })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_About')
  }
}
