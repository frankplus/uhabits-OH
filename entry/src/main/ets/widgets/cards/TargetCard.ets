// The target card: a measurable habit's progress towards its target today, this week, month, quarter and year.
import { Type } from '../../theme/Theme';

@Entry
@Component
struct TargetCard {
  @LocalStorageProp('habitId') habitId: number = 0;
  @LocalStorageProp('name') name: string = '';
  @LocalStorageProp('color') color: number = 0xFF1976D2;
  @LocalStorageProp('target') target: number = 0;
  @LocalStorageProp('values') values: number[] = [];
  @LocalStorageProp('targets') targets: number[] = [];
  @LocalStorageProp('unit') unit: string = '';
  @LocalStorageProp('labels') labels: string[] = [];
  @LocalStorageProp('alpha') alpha: number = 255;

  private track: number = 0x33FFFFFF;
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

  private valueAt(index: number): number {
    const value = this.values[index];
    return value === undefined ? 0 : value;
  }

  private targetAt(index: number): number {
    const value = this.targets[index];
    return value === undefined ? 0 : value;
  }

  private labelAt(index: number): string {
    const label = this.labels[index];
    return label === undefined ? '' : label;
  }

  private ratio(index: number): number {
    const target = this.targetAt(index);
    if (target <= 0) {
      return 1;
    }
    return Math.max(0, Math.min(1, this.valueAt(index) / target));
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
        Text(`${this.target} ${this.unit}`)
          .fontSize(Type.secondary)
          .fontColor(this.textColor())
          .opacity(0.8)
      }
      .width('100%')

      ForEach(this.values, (value: number, index: number) => {
        Column({ space: 1 }) {
          Row() {
            Text(this.labelAt(index))
              .fontSize(Type.caption)
              .fontColor(this.textColor())
              .layoutWeight(1)
            Text(`${this.valueAt(index)} / ${this.targetAt(index)}`)
              .fontSize(Type.caption)
              .fontColor(this.textColor())
              .opacity(0.8)
          }
          .width('100%')
          Progress({ value: this.ratio(index), total: 1, type: ProgressType.Linear })
            .width('100%')
            .height(4)
            .color(this.color & 16777215)
            .backgroundColor(this.track)
        }
        .width('100%')
      }, (value: number, index: number) => `${index}_${value}_${this.targetAt(index)}`)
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
