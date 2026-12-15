// One of the two habit types offered when a habit is added (select_habit_type.xml): the original's card with a
// bold title and, under it, the examples of what belongs in such a habit. A Button, so the platform draws the
// press and a screen reader announces a tap, and two of them with a gap read as two choices and not as prose.
import { AppColors, Radius, Space, Type } from '../../theme/Theme';

@ComponentV2
export struct HabitTypeCard {
  /** "Yes or No", "Measurable": the type's name, in the original's bold title. */
  @Param title: ResourceStr = '';
  /** The line under it ("e.g. Did you wake up early today? …"), in the original's secondary text. */
  @Param example: ResourceStr = '';
  @Param eid: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Column({ space: Space.xs }) {
        Text(this.title)
          .width('100%')
          .fontSize(Type.subtitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.example)
          .width('100%')
          .fontSize(Type.secondary)
          .fontColor(AppColors.textSecondary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .id(this.eid)
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.m })
    .backgroundColor(AppColors.field)
    .borderRadius(Radius.s)
    .onClick(() => {
      this.onTap();
    })
  }
}