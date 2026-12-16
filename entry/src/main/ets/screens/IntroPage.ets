// Screen "Intro": the first start's three-slide introduction, and the app's home.
//
// The launch screen on a fresh install is the intro (the recorded launch state s01). Once it is
// done the home shows the habit list. The list is the navigation host's own content while the intro
// is seen, so its HomeShown reload keeps working; a pushed screen popping back makes the nav bar
// visible again, which is what reloads it. Keep the root id 'page_Intro'.
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space, Type } from '../theme/Theme';
import { IconButton, Icons, Snackbar } from '../kit/Kit';
import { HabitListPage } from './HabitListPage';
import { SettingsStore } from '../model/SettingsStore';

const TAG = 'Intro';

@ComponentV2
export struct IntroPage {
  @Local slide: number = 0;
  @Local seen: boolean = false;
  @Local errorShown: boolean = false;
  private dotIndexes: number[] = [0, 1, 2];

  private titles: Resource[] = [
    $r('app.string.intro_title_1'),
    $r('app.string.intro_title_2'),
    $r('app.string.intro_title_4')
  ];
  private descriptions: Resource[] = [
    $r('app.string.intro_description_1'),
    $r('app.string.intro_description_2'),
    $r('app.string.intro_description_4')
  ];
  private images: Resource[] = [
    $r('app.media.intro_1'),
    $r('app.media.intro_2'),
    $r('app.media.intro_3')
  ];
  private backgrounds: Resource[] = [
    $r('app.color.Intro_slide_1'),
    $r('app.color.Intro_slide_2'),
    $r('app.color.Intro_slide_3')
  ];

  aboutToAppear(): void {
    try {
      this.seen = SettingsStore.getInstance().getIntroSeen();
    } catch (err) {
      hilog.error(0x0001, TAG, 'introSeen read failed: %{public}s', JSON.stringify(err));
      this.seen = false;
      this.errorShown = true;
    }
  }

  private finish(): void {
    this.seen = true;
    SettingsStore.getInstance().setIntroSeen(true).catch((err: Error) => {
      hilog.error(0x0001, TAG, 'introSeen write failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    });
  }

  private next(): void {
    if (this.slide >= this.titles.length - 1) {
      this.finish();
    } else {
      this.slide++;
    }
  }

  @Builder
  slideView() {
    Column() {
      Text(this.titles[this.slide])
        .fontSize(Type.display)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.Intro_on_slide'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .id('intro_title')
        .margin({ top: 64 })
      Column() {
        Image(this.images[this.slide])
          .objectFit(ImageFit.Contain)
          .width('74%')
          .constraintSize({ maxHeight: '100%' })
          .id('intro_image')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      Text(this.descriptions[this.slide])
        .fontSize(Type.subtitle)
        .fontColor($r('app.color.Intro_on_slide'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .padding({ left: Space.xl, right: Space.xl })
        .id('intro_description')
        .margin({ bottom: 96 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  dots() {
    Row({ space: Space.s }) {
      ForEach(this.dotIndexes, (index: number) => {
        Circle({ width: 8, height: 8 })
          .fill(index === this.slide ? $r('app.color.Intro_on_slide') : $r('app.color.Intro_dot_inactive'))
      })
    }
  }

  @Builder
  controls() {
    Row() {
      Stack() {
        Circle({ width: 56, height: 56 }).fill($r('app.color.Intro_control_fill'))
        Column() {
          Text($r('app.string.intro_skip'))
            .fontSize(Type.body)
            .fontColor($r('app.color.Intro_on_slide'))
        }
        .id('skip')
        .width(56)
        .height(56)
        .justifyContent(FlexAlign.Center)
        .onClick(() => { this.finish(); })
      }
      this.dots()
      Stack() {
        Circle({ width: 48, height: 48 }).fill($r('app.color.Intro_control_fill'))
        IconButton({
          symbol: this.slide >= this.titles.length - 1 ? Icons.check : Icons.forward,
          label: this.slide >= this.titles.length - 1 ? $r('app.string.intro_done') : $r('app.string.intro_next'),
          eid: 'next',
          tint: $r('app.color.Intro_on_slide'),
          onTap: () => { this.next(); }
        })
      }
    }
    .width('100%')
    .padding({ left: Space.xl, right: Space.xl, bottom: Space.xl })
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Stack() {
      if (this.seen) {
        HabitListPage()
      } else {
        Stack({ alignContent: Alignment.Bottom }) {
          this.slideView()
          this.controls()
        }
        .width('100%')
        .height('100%')
        .backgroundColor(this.backgrounds[this.slide])
        .id('intro_slide')
      }
      if (this.errorShown) {
        Snackbar({ message: $r('app.string.could_not_save'), eid: 'intro_error', lifted: false })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.seen ? AppColors.background : this.backgrounds[this.slide])
    .id('page_Intro')
  }
}
