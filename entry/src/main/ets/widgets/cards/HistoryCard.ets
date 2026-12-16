// The history card: the recent days as a grid, one column per week, one cell per day, with a dot on the days
// that carry a note. The day values come straight from the payload (unknown -1, no 0, automatic 1, manual 2,
// skipped 3, or a measurable value in thousandths).
import { Type } from '../../theme/Theme';

@Entry
@Component
struct HistoryCard {
  @LocalStorageProp('habitId') habitId: number = 0;
  @LocalStorageProp('name') name: string = '';
  @LocalStorageProp('color') color: number = 0xFF1976D2;
  @LocalStorageProp('weeks') weeks: number[][] = [];
  @LocalStorageProp('firstWeekday') firstWeekday: number = 0;
  @LocalStorageProp('todayIndex') todayIndex: number = 0;
  @LocalStorageProp('notesDays') notesDays: number[] = [];
  @LocalStorageProp('alpha') alpha: number = 255;

  private off: number = 0x22FFFFFF;
  private skipped: number = 0x66FFFFFF;
  private note: number = 0xFFFFFFFF;
  private onLight: number = 0xFFFFFFFF;
  private onDark: number = 0xFF212121;
  private cardPadding: number = 12;
  private cell: number = 10;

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

  private cellColor(value: number): number {
    if (value === -1 || value === 0) {
      return this.off;
    }
    if (value === 1) {
      return 110 * 16777216 + (this.color & 16777215);
    }
    if (value === 3) {
      return this.skipped;
    }
    return this.color & 16777215;
  }

  private hasNote(cell: number): boolean {
    return this.notesDays.indexOf(cell) >= 0;
  }

  build() {
    Column({ space: 6 }) {
      Text(this.name)
        .fontSize(Type.body)
        .fontColor(this.textColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: 2 }) {
        ForEach(this.weeks, (week: number[], weekIndex: number) => {
          Column({ space: 2 }) {
            ForEach(week, (value: number, rowIndex: number) => {
              Stack({ alignContent: Alignment.Center }) {
                Rect()
                  .width(this.cell)
                  .height(this.cell)
                  .radius(2)
                  .fill(this.cellColor(value))
                if (this.hasNote(weekIndex * 7 + rowIndex)) {
                  Circle()
                    .width(3)
                    .height(3)
                    .fill(this.note)
                }
              }
              .width(this.cell)
              .height(this.cell)
            }, (value: number, rowIndex: number) => `${weekIndex}_${rowIndex}_${value}`)
          }
        }, (week: number[], weekIndex: number) => `${weekIndex}_${week.join(',')}`)
      }
      .width('100%')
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
