// Parts of the About screen: the header card (the app's icon, its name and version), the Links card, the
// Developers list and the Translators list. The developer and translator names and the language headings are
// the original's about.xml and about_translators.xml, verbatim; they are data, not UI strings.
import { AppColors, Radius, Space, Type } from '../../theme/Theme';
import { ListRow } from '../../kit/Kit';
import { Links } from '../../common/Links';

/** One line of the Translators list: a language heading, or a person's name. */
export interface AboutListEntry {
  text: string;
  language: boolean;
}

const lang = (text: string): AboutListEntry => ({ text: text, language: true });
const who = (text: string): AboutListEntry => ({ text: text, language: false });

export const ABOUT_DEVELOPERS: string[] = [
  'Álinson S. Xavier (@iSoron)',
  'Quentin Hibon (@hiqua)',
  'Oleg Ivashchenko (@olegivo)',
  'Kristian Tashkov (@KristianTashkov)',
  'Jakub Kalinowski (@kalina559)',
  'Rechee Jozil (@recheej)',
  'Sebastian Gallese (@sgallese)',
  'Luboš Luňák (@llunak)',
  'Bindu (@vbh)',
  'Victor Yu (@vyu1)',
  'Christoph Hennemann (@chennemann)',
  'Денис (@sciamano)',
  'Joseph Tran (@JotraN)',
  'Nikhil (@regularcoder)',
  'JanetQC',
];

export const ABOUT_TRANSLATORS: AboutListEntry[] = [
  lang('Bahasa Indonesia'),
  who('Angga Rifandi'),
  who('Dika Fitrian Dwi Putra'),
  who('Heru Yen'),
  who('Intan Ayunda'),
  who('Neysa Nasywa'),
  who('azzamsa'),
  who('raden20'),
  lang('Català'),
  who('David Nos'),
  who('carllacan'),
  lang('Cрпски'),
  who('Rancher'),
  lang('Dansk'),
  who('Aputsiak Niels Janussen'),
  who('Sølv Ræven'),
  who('Yussuf'),
  who('fbruna17'),
  lang('Deutsch'),
  who('Can Altas'),
  who('Laura Sophie'),
  who('Marius Teufelweich'),
  who('Matthias Meisser'),
  who('Michael'),
  who('Tad Wohlrapp'),
  who('cobalt59'),
  who('fabian.bouchal'),
  who('sojusnik'),
  who('tat bz'),
  lang('Español'),
  who('Ander Raso Vazquez'),
  who('Brenda Correa'),
  who('Eilif Adelvice'),
  who('Iabin Arteaga'),
  who('Sebastian05067'),
  who('Susanamesa'),
  who('luiandresgonzalez'),
  lang('Esperanto'),
  who('4001982248998'),
  who('marco.baturan'),
  lang('Euskara'),
  who('Beriain'),
  who('Osoitz'),
  who('beriain'),
  lang('Français'),
  who('François Mahé'),
  who('Mathis Chenuet'),
  who('Michael Faille'),
  who('Pierre GALIEGUE'),
  who('Samuel Guay'),
  who('Thibaut Girka'),
  who('Tiralka'),
  who('_translator'),
  who('roptat'),
  lang('Fārsi'),
  who('Behnood HRazy'),
  who('Eman'),
  who('Saeed Esmaili'),
  lang('Georgian'),
  who('Avalysion'),
  lang('Hindi'),
  who('Ravi Rami'),
  who('Vijaykumar Borkar'),
  who('vinayak sharma'),
  lang('Hrvatski'),
  who('Ivan Krušlin'),
  who('Ivan Vlahov'),
  lang('Icelandic'),
  who('strikeCunny2245'),
  lang('Italiano'),
  who('Marco Cavazza'),
  who('androide74'),
  lang('Magyar'),
  who('Balázs Keresztury'),
  who('Isti'),
  who('gapszi'),
  lang('Malayalam'),
  who('Mathew TK'),
  lang('Nederlands'),
  who('Blinkin'),
  who('Bryanx'),
  who('Jelle den Butter'),
  who('Mark Macaré'),
  who('chrrris1987'),
  lang('Norsk'),
  who('nitovf9292'),
  lang('Polski'),
  who('Adam Jurkiewicz'),
  who('Arkadiusz Bubak'),
  who('Jan Wojtecki'),
  who('plitwin'),
  lang('Português'),
  who('Alinson Xavier'),
  who('Bernardo Lopes'),
  who('Gustavo Lima'),
  who('Martim Parente'),
  who('Sofia Neves'),
  who('Thamara Andrade'),
  lang('Română'),
  who('Alex V.'),
  who('Andreea Muscalagiu'),
  who('Andrei Pleș'),
  who('StoP4Me'),
  who('bearsdens'),
  lang('Slovak'),
  who('dukelc'),
  lang('Slovenian'),
  who('dusanstrgar'),
  lang('Slovenščina'),
  who('Dušan Strgar'),
  lang('Suomen kieli'),
  who('Antti Kallio'),
  who('Elina Salminen'),
  who('Sofia Veijonen'),
  lang('Svenska'),
  who('Alexander Jansson'),
  who('David'),
  who('Robin'),
  lang('Telugu'),
  who('easyrepro'),
  lang('Tiếng Việt'),
  who('Anh Quân'),
  who('Huy Ngo'),
  who('Lương Vĩnh Khang'),
  who('Trần Thái'),
  who('bruhwut'),
  who('pnhpnh'),
  lang('Türkçe'),
  who('Alparslan Şakçi'),
  who('Caner Başaran'),
  who('Evren'),
  who('Ishmaeel'),
  who('hodanli'),
  lang('Čeština'),
  who('Radek Kuklík'),
  who('Tomáš Borovec'),
  who('andaryon'),
  who('boban77'),
  lang('Ελληνικά'),
  who('Alexander Haronitakis'),
  who('Andreas Michelakis'),
  who('DionysosDV'),
  who('c.m'),
  lang('Български'),
  who('Mihail Stefanov'),
  lang('Русский'),
  who('Andrew Firnes'),
  who('Diana Karaseva'),
  who('Dmitriy Bogdanov'),
  who('Tanya'),
  who('engineeringforgood'),
  lang('Українська'),
  who('Andrij Mizyk'),
  who('Oglaigh Rystard'),
  who('Prosta4ok_ua'),
  who('Rystard'),
  who('Yurii Stavytskyi'),
  who('taras-ko'),
  lang('српски'),
  who('OP Smosher'),
  who('Slobodan Simić'),
  who('Đorđe Vasiljević'),
  lang('עברית‎'),
  who('Ohad Edri'),
  who('Omry Cohen'),
  who('Yoav Argov'),
  lang('العَرَبِية‎'),
  who('Al Alloush'),
  who('Boula'),
  who('Israa Z'),
  who('Mahdi Nasiri'),
  who('Michael Malak'),
  who('Saeed Esmaili'),
  who('Sief Tarek'),
  who('alalloush'),
  who('mohmans'),
  who('reyhoon'),
  lang('فارسی‎'),
  who('Mahdi Nasiri'),
  lang('हिन्दी'),
  who('Aman Satnami'),
  who('Niraj Yadav'),
  lang('தமிழ்‎'),
  who('Anshoe'),
  who('Aravinth_Earth'),
  who('Magimai Prakasam'),
  who('Mohammed Imthath'),
  who('magimai'),
  lang('中文'),
  who('Bowie Chen'),
  who('JY3'),
  who('Jo Chuang'),
  who('JoeLi'),
  who('KMakoto'),
  who('Lee'),
  who('Limin Lu'),
  who('Liveeasy'),
  who('Star7'),
  who('Ting-Hua'),
  who('XuToTo'),
  who('hypnotichemionus'),
  who('yoding'),
  who('黄克'),
  lang('日本語'),
  who('Naofumi F'),
  who('Tomairuka'),
  who('ayane.m'),
  who('mimizuk'),
  who('pi hobbes'),
  who('yukitsubaki'),
  who('長谷川知里'),
  lang('한국어'),
  who('Josh Graham'),
  who('PILHA PARK'),
  who('Seoyul'),
  who('Sumin Son'),
];

/** The app's icon, name and version, centred at the top of the page. */
@ComponentV2
export struct AboutHeaderCard {
  @Param version: string = '';
  @Event onVersionTap: () => void = () => {
  };

  build() {
    Column({ space: Space.s }) {
      Image($r('app.media.intro_1'))
        .objectFit(ImageFit.Contain)
        .width(100)
        .height(100)
      Text($r('app.string.about_app_name'))
        .id('about_app_name')
        .fontSize(Type.subtitle)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.brand)
        .width('100%')
        .textAlign(TextAlign.Center)
        .constraintSize({ minHeight: 24 })
      Text($r('app.string.about_version', this.version))
        .id('about_version')
        .fontSize(Type.body)
        .fontColor(AppColors.textSecondary)
        .width('100%')
        .textAlign(TextAlign.Center)
        .constraintSize({ minHeight: 32 })
        .onClick(() => {
          this.onVersionTap();
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .padding(Space.l)
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
  }
}

/** The Links card: each row opens its URL through the page (Links.open). */
@ComponentV2
export struct AboutLinksCard {
  @Event onOpen: (url: string) => void = (url: string) => {
  };

  @Builder
  heading() {
    Text($r('app.string.about_links'))
      .id('about_links')
      .fontSize(Type.subtitle)
      .fontColor(AppColors.brand)
      .width('100%')
      .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.s })
  }

  build() {
    Column() {
      this.heading()
      ListRow({
        title: $r('app.string.about_rate'),
        eid: 'about_rate',
        chevron: true,
        onTap: () => { this.onOpen(Links.RATE); }
      })
      ListRow({
        title: $r('app.string.about_feedback'),
        eid: 'about_feedback',
        chevron: true,
        onTap: () => { this.onOpen(Links.FEEDBACK); }
      })
      ListRow({
        title: $r('app.string.about_translate'),
        eid: 'about_translate',
        chevron: true,
        onTap: () => { this.onOpen(Links.TRANSLATE); }
      })
      ListRow({
        title: $r('app.string.about_source'),
        eid: 'about_source',
        chevron: true,
        onTap: () => { this.onOpen(Links.SOURCE); }
      })
      ListRow({
        title: $r('app.string.about_privacy'),
        eid: 'about_privacy',
        chevron: true,
        onTap: () => { this.onOpen(Links.PRIVACY); }
      })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
    .clip(true)
  }
}

/** The Developers list, with the row that opens the code-contributors page. */
@ComponentV2
export struct AboutDevelopersCard {
  @Event onOpen: (url: string) => void = (url: string) => {
  };

  build() {
    Column() {
      Text($r('app.string.about_developers'))
        .id('about_developers')
        .fontSize(Type.subtitle)
        .fontColor(AppColors.brand)
        .width('100%')
        .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.s })
      ForEach(ABOUT_DEVELOPERS, (name: string) => {
        Text(name)
          .fontSize(Type.subtitle)
          .fontColor(AppColors.textPrimary)
          .width('100%')
          .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
      }, (name: string) => name)
      ListRow({
        title: $r('app.string.about_contributors'),
        eid: 'about_contributors',
        onTap: () => { this.onOpen(Links.CONTRIBUTORS); }
      })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
    .clip(true)
  }
}

/** The Translators list: a language heading, then its translators, as the original's about_translators.xml. */
@ComponentV2
export struct AboutTranslatorsCard {
  build() {
    Column() {
      Text($r('app.string.about_translators'))
        .id('about_translators')
        .fontSize(Type.subtitle)
        .fontColor(AppColors.brand)
        .width('100%')
        .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.s })
      ForEach(ABOUT_TRANSLATORS, (entry: AboutListEntry, index: number) => {
        Text(entry.text)
          .fontSize(entry.language ? Type.secondary : Type.subtitle)
          .fontWeight(entry.language ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(entry.language ? AppColors.textSecondary : AppColors.textPrimary)
          .textAlign(entry.language ? TextAlign.Center : TextAlign.Start)
          .backgroundColor(entry.language ? AppColors.field : Color.Transparent)
          .width('100%')
          .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
      }, (entry: AboutListEntry, index: number) => `${index}_${entry.text}`)
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
    .clip(true)
  }
}
