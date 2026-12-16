// The frequency card: how often the habit is done on each weekday, as seven bars with their labels.
import { Type } from '../../theme/Theme';

@Entry
@Component
struct FrequencyCard {
  @LocalStorageProp('habitId') habitId: number = 0;
  @LocalStorageProp('name') name: string = '';
  @LocalStorageProp('color') color: number = 0xFF1976D2;
  @LocalStorageProp('bars') bars: number[] = [];
  @LocalStorageProp('labels') labels: string[] = [];
  @LocalStorageProp('alpha') alpha: number = 255;

  private onLight: number = 0xFFFFFFFF;
  private onDark: number = 0xFF212121;
  private cardPadding: number = 12;
  private chartHeight: number = 52;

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

  private barHeight(bar: number): number {
    return Math.max(2, Math.round((Math.max(0, Math.min(100, bar)) / 100) * this.chartHeight));
  }

  private labelAt(index: number): string {
    const label = this.labels[index];
    return label === undefined ? '' : label;
  }

  build() {
    Column({ space: 6 }) {
      Text(this.name)
        .fontSize(Type.body)
        .fontColor(this.textColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: 4 }) {
        ForEach(this.bars, (bar: number, index: number) => {
          Column({ space: 2 }) {
            Rect()
              .width(14)
              .height(this.barHeight(bar))
              .radius(2)
              .fill(this.color & 16777215)
            Text(this.labelAt(index))
              .fontSize(Type.caption)
              .fontColor(this.textColor())
              .opacity(0.8)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .justifyContent(FlexAlign.End)
        }, (bar: number, index: number) => `${index}_${bar}`)
      }
      .width('100%')
      .height(this.chartHeight + 16)
      .alignItems(VerticalAlign.Bottom)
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
