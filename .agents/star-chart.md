# Star Chart

The star-chart look (星官箋) is this fork's own layer over `prism_ui`: an ink-indigo night or rice paper page, gilt
lines, serif titles, and the Northern Dipper on the dashboard. It is on by default. [surfaces.md](surfaces.md) still
decides levels, state colors, press and navigation; this file lists only what the look adds and where it departs.

## Two Switches

The look has two independent settings, and a widget must ask the right one.

- **Palette**: `AppColorStyle` in `lib/ui/color_style.dart`. `xingGuan` is the hand-tuned `toStarChart()` scheme, and
  `ziFu`, `qingLu` and `shuiMo` tint the same tones. A seed other than the default 泥金 replaces only the accent.
- **Decorations**: `ThemeProps.starChart`, read through `StarChartScope.of(context)`: frames, serif titles, gilt icons,
  the backdrop, `YaoSwitch`. They show under any palette, the classic ones included.

With the decorations off, every stand-in returns the plain `prism_ui` widget. `StarChartScope.litOf` says whether the
core runs; only what brightens with it reads that.

## Colors

`StarChartColors` in `lib/ui/star_chart.dart` holds the gilt and the scheme's roles.

| Name                            | Use                                                                   |
|---------------------------------|-----------------------------------------------------------------------|
| `giltOf`                        | lines, icons and marks; 3:1 on the light page, so never text          |
| `giltTextOf`                    | section titles                                                        |
| `hairlineOf`                    | a frame or ruled line at rest                                         |
| `chosenHairlineOf`              | the frame of the selected box                                         |
| `goldInk`                       | the default seed, which `appColorScheme` recognizes; not a text color |
| `goldText`                      | light `primary`: links, checks, filled buttons                        |
| `StarPalette` (`star_badge.dart`) | the painted stars of the dashboard: gold for download, violet for upload |

- Text keeps 4.5:1 on the page and on a card in both modes, and so does the text on `primary`.
  `test/ui/star_chart_test.dart` checks the default palette; a user's own seed is not covered.
- Errors take `ColorScheme.error` (朱砂) and success the scheme's status roles, never a gilt or violet.
- Ordinary widgets take a `ColorScheme` role or a name above. A hex literal belongs only to these palettes and to a
  painter's own shading, such as the plate's disc or a gloss.

## Frames

文武邊, a firm line at the edge and a fine one inside it, is the one exception to "nothing draws an outline". It marks
a whole card or grouped run and never replaces the step between levels: with the frame removed, the box must still
stand out from its page.

- `Card` and the grouped lists of `lib/ui/star_list.dart` frame themselves. A hand-made card surface takes
  `StarFramed`. Import `package:fl_clash/ui/ui.dart`, which hides the `prism_ui` names these replace.
- One frame per box. A card nested in a framed box passes `framed: false`; rows inside a framed group draw none.
- A small tile in a grid keeps the edge alone, `frameInner: false`; a proxy tile gains the inner line while in use.
- Two boxes that read as one, a header over its rows, use `openTop` and `openBottom`.
- An error card has no frame, because `errorContainer` already marks it.
- Selection darkens the frame as well as showing the `SelectionBadge`; the frame is never the only sign.

## Type

`StarChartScope.titleOf` turns a style into a serif title. Use it for page titles, section titles, dashboard card
and row titles, and the live status message's title. Body text, labels, buttons, values and figures stay in the app's
sans, and a figure in tabular digits: serif strokes thin out at small sizes. Start from an `AppTextStyle` and never set
the family at a call site.

`HanFont` in `lib/ui/fonts.dart` picks the bundled Noto pair, sans and serif, for the locale: Simplified or Traditional
Chinese, Japanese or Korean first, then the other three for characters its subset lacks, then the system's fonts. The
serif is bundled in one weight, semibold. The star plate is the exception: `starPlateGlyphs` draws its twelve branches
in `NotoSerifSC` under every locale. New UI text may need characters the subsets lack; `tool/subset_fonts.py` rebuilds
them.

## Motifs

Each motif has one meaning, and a screen shows it only for that. `DipperGauge`, `StarBadge` and `PoleStarHalo` stand
whatever the decorations setting; the others come with it.

| Motif                       | Where                   | Says                                                       |
|-----------------------------|-------------------------|------------------------------------------------------------|
| `StarPlateToggle`           | dashboard start button  | off, starting, on, stopping or failed, from the real state |
| `DipperGauge`               | network speed           | handle for upload, bowl for download                       |
| `StarBadge`                 | exit flag               | its stars light in turn while the exit is checked          |
| `PoleStarHalo`              | behind the start button with the decorations off | run time, one turn in two minutes  |
| `StarChartBackdrop`         | full pages              | dim at rest, bright while the core runs                    |
| `YaoSwitch`                 | every switch            | a broken line for off, a whole one for on                  |

- A motif follows the real state: the plate lights fully only once the core has started.
- The Dipper keeps its true relative positions where it stands as an asterism, as in `DipperGauge`.
- A motif never carries a value alone. The figure, label or tooltip beside it says the same, and the control holds the
  `Semantics`; the painting itself has none.
- The theme page's preview (`lib/views/theme_preview.dart`) repaints the dashboard by hand. Change both together.

## Motion

Every star animation honors reduced motion: an implicit one takes `context.motionDuration`, and a controller that
repeats checks `context.disableAnimations` and rests at its settled frame. Nothing redraws on every frame while the
core merely runs: the halo and the plate move on the run time's ticks. The backdrop at rest is one cached image.
