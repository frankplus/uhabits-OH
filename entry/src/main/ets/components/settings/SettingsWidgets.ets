// The widget-opacity picker of Settings: the original's six steps (100/80/60/40/20/0%), as ChoiceRows in a dialog.
// A pick hands the stored alpha (255/204/153/102/51/0) to the page, which writes it through SettingsStore.
import { Space } from '../../theme/Theme';
import { ChoiceRow } from '../../kit/Kit';

@ComponentV2
export struct WidgetOpacityPicker {
  @Param selected: number = 255;
  @Event onPick: (value: number) => void = (value: number) => {};

  build() {
    Column({ space: Space.xs }) {
      ChoiceRow({
        title: $r('app.string.widget_opacity_100'),
        selected: this.selected === 255,
        eid: 'widget_opacity_100',
        onTap: () => { this.onPick(255); }
      })
      ChoiceRow({
        title: $r('app.string.widget_opacity_80'),
        selected: this.selected === 204,
        eid: 'widget_opacity_80',
        onTap: () => { this.onPick(204); }
      })
      ChoiceRow({
        title: $r('app.string.widget_opacity_60'),
        selected: this.selected === 153,
        eid: 'widget_opacity_60',
        onTap: () => { this.onPick(153); }
      })
      ChoiceRow({
        title: $r('app.string.widget_opacity_40'),
        selected: this.selected === 102,
        eid: 'widget_opacity_40',
        onTap: () => { this.onPick(102); }
      })
      ChoiceRow({
        title: $r('app.string.widget_opacity_20'),
        selected: this.selected === 51,
        eid: 'widget_opacity_20',
        onTap: () => { this.onPick(51); }
      })
      ChoiceRow({
        title: $r('app.string.widget_opacity_0'),
        selected: this.selected === 0,
        eid: 'widget_opacity_0',
        onTap: () => { this.onPick(0); }
      })
    }
    .width('100%')
  }
}
