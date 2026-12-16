// The streaks card: the best streak and the one running today, each with its date range.
import { Type } from '../../theme/Theme';

@Entry
@Component
struct StreakCard {
  @LocalStorageProp('habitId') habitId: number = 0;
  @LocalStorageProp('name') name: string = '';
  @LocalStorageProp('color') color: number = 0xFF1976D2;
  @LocalStorageProp('bestLen') bestLen: number = 0;
  @LocalStorageProp('bestRange') bestRange: string = '';
  @LocalStorageProp('curLen') curLen: number = 0;
  @LocalStorageProp('curRange') curRange: string = '';
  @LocalStorageProp('alpha') alpha: number = 255;

  private dividerColor: number = 0x33FFFFFF;
  private onLight: number = 0xFFFFFFFF;
  private onDark: number = 0xFF212121;
  private cardPadding: number = 12;

  private cardBackground(): number {
    const opacity = Math.max(0, Math.min(255, Math.round(this.alpha)));
    return opacity * 16777216 + (this.color & 16777215);
  }

  private textColor(): number {
    const red = (this.color >> 16) & 0xFF;
    const green = (this.color >> 8) & 0xFF;
    const blue = this.color & 0xFF;
    return 0.299 * red + 0.587 * green + 0.114 * blue > 160 ? this.onDark : this.onLight;
  }

  build() {
    Column({ space: 4 }) {
      Text(this.name)
        .fontSize(Type.body)
        .fontColor(this.textColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: 6 }) {
        Text(`${this.bestLen}`)
          .fontSize(Type.display)
          .fontColor(this.textColor())
        Text(this.bestRange)
          .fontSize(Type.caption)
          .fontColor(this.textColor())
          .opacity(0.8)
          .layoutWeight(1)
          .maxLines(2)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      Divider()
        .color(this.dividerColor)
        .width('100%')
      Row({ space: 6 }) {
        Text(`${this.curLen}`)
          .fontSize(Type.subtitle)
          .fontColor(this.textColor())
        Text(this.curRange)
          .fontSize(Type.caption)
          .fontColor(this.textColor())
          .opacity(0.8)
          .layoutWeight(1)
          .maxLines(2)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding(this.cardPadding)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.cardBackground())
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        bundleName: 'com.oniro.factory.uhabits',
        abilityName: 'EntryAbility',
        params: { loop_action: 'open_habit', habit_id: this.habitId }
      });
    })
  }
}
