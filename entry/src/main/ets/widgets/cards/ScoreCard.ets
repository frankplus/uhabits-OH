// The score card: the habit strength over time as a small bar chart, with the current percentage and the
// interval's name. The points are already 0-100 in the payload.
import { Type } from '../../theme/Theme';

@Entry
@Component
struct ScoreCard {
  @LocalStorageProp('habitId') habitId: number = 0;
  @LocalStorageProp('name') name: string = '';
  @LocalStorageProp('color') color: number = 0xFF1976D2;
  @LocalStorageProp('scoreText') scoreText: string = '0%';
  @LocalStorageProp('points') points: number[] = [];
  @LocalStorageProp('bucketLabel') bucketLabel: string = '';
  @LocalStorageProp('alpha') alpha: number = 255;

  private track: number = 0x33FFFFFF;
  private onLight: number = 0xFFFFFFFF;
  private onDark: number = 0xFF212121;
  private cardPadding: number = 12;
  private chartHeight: number = 56;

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

  private barHeight(point: number): number {
    return Math.max(2, Math.round((Math.max(0, Math.min(100, point)) / 100) * this.chartHeight));
  }

  build() {
    Column({ space: 4 }) {
      Row() {
        Text(this.name)
          .fontSize(Type.body)
          .fontColor(this.textColor())
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.scoreText)
          .fontSize(Type.subtitle)
          .fontColor(this.textColor())
      }
      .width('100%')

      Row({ space: 1 }) {
        ForEach(this.points, (point: number, index: number) => {
          Rect()
            .width(4)
            .height(this.barHeight(point))
            .radius(2)
            .fill(this.color & 16777215)
        }, (point: number, index: number) => `${index}_${point}`)
      }
      .width('100%')
      .height(this.chartHeight)
      .alignItems(VerticalAlign.Bottom)
      .backgroundColor(this.track)
      .borderRadius(4)
      .padding(2)

      Text(this.bucketLabel)
        .fontSize(Type.caption)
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
        params: { loop_action: 'open_habit', habit_id: this.habitId }
      });
    })
  }
}
