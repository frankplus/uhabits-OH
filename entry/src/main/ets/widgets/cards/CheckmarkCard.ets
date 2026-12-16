// The checkmark card: today's mark, the habit strength as a ring and the habit's name. Every string is already
// formatted in the payload; this only lays it out. Tapping posts the same loop_action a list long-press does.
// An ArkTS card may not use the kit (it is @ComponentV2), so the few neutral colours it needs are plain numbers.
import { Type } from '../../theme/Theme';
import { today } from '../../common/DateUtils';

@Entry
@Component
struct CheckmarkCard {
  @LocalStorageProp('habitId') habitId: number = 0;
  @LocalStorageProp('name') name: string = '';
  @LocalStorageProp('color') color: number = 0xFF1976D2;
  @LocalStorageProp('value') value: number = -1;
  @LocalStorageProp('isNumerical') isNumerical: boolean = false;
  @LocalStorageProp('valueText') valueText: string = '';
  @LocalStorageProp('scoreText') scoreText: string = '0%';
  @LocalStorageProp('dayLabel') dayLabel: string = '';
  @LocalStorageProp('alpha') alpha: number = 255;

  private track: number = 0x33FFFFFF;
  private onLight: number = 0xFFFFFFFF;
  private onDark: number = 0xFF212121;
  private cardPadding: number = 12;

  /** The habit colour at the card's opacity: the widget background the setting makes more or less transparent. */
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

  private score(): number {
    const parsed = Number.parseFloat(this.scoreText.replace('%', ''));
    return Number.isFinite(parsed) ? parsed : 0;
  }

  build() {
    Column({ space: 4 }) {
      Text(this.dayLabel)
        .fontSize(Type.caption)
        .fontColor(this.textColor())
        .opacity(0.8)
      Stack({ alignContent: Alignment.Center }) {
        Progress({ value: this.score(), total: 100, type: ProgressType.Ring })
          .width(76)
          .height(76)
          .color(this.color & 16777215)
          .backgroundColor(this.track)
          .style({ strokeWidth: 7 })
        Text(this.valueText)
          .fontSize(Type.title)
          .fontColor(this.textColor())
          .maxLines(1)
      }
      Text(this.name)
        .fontSize(Type.body)
        .fontColor(this.textColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .padding({ left: this.cardPadding, right: this.cardPadding })
      Text(this.scoreText)
        .fontSize(Type.secondary)
        .fontColor(this.textColor())
        .opacity(0.8)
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
        params: { loop_action: 'toggle_entry', habit_id: this.habitId, day: today() }
      });
    })
  }
}
