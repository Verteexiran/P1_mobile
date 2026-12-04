# Tempo design spec v3: Emerald Noir, calm and anchored

Read before any UI work. If a task conflicts with this file, stop and report.
v3 keeps the v2 foundation (dark only, palette, type, Persian rules) and adds visual anchors so rows never feel empty.

## 1. Principles
1. Numbers are the hero. One hero per screen: the single most important number uses display (40/52 w700).
2. Mint is the only accent: primary action, selected state, focus border, chart line. Never a large fill behind text.
3. Group related rows in ONE framed surface (AppListGroup) with 1 px dividers. One standalone AppCard per screen at most, for the one primary thing (today summary, chart).
4. Calm status: a StatusChip (dot plus word). No red rings. Coral is for form errors only.
5. No shadows, no gradients (exception: soft fade under the chart line), no emoji, no illustrations. The logo appears only on the welcome screen. Icons appear only inside the standard icon tile.
6. Persian first: Persian digits, Jalali dates, generous line height, correct RTL for units, emails, phones.
7. Consistent over clever: same paddings, radii, tile size and row heights everywhere.
8. Anchored rows: every row has a visual anchor (icon tile) at its start and an emphasized value or chevron at its end. No lone floating icons.

## 2. Color (only via context.tokens, never hex in feature code)
- page: tokens.background
- group or card: tokens.surface
- raised (nav bar, sheets, inactive icon tile): tokens.surfaceElevated + 1 px tokens.outline
- hairline: tokens.outline
- text: tokens.text; secondary: tokens.textMuted; dates and helpers: tokens.textSubtle
- accent: tokens.primary; selected or active fill: tokens.primarySoft; text on accent: tokens.onPrimary
- status: normal = tokens.primary dot; attention and out of range = tokens.warning dot, always with the existing status word. Never danger or coral.
- unused: accentGold; berry only as AI bubble tint (berrySoft)
- The add action is a 56 px mint circle (tokens.primary) with a tokens.onPrimary icon.

## 3. Type (Vazirmatn 400/500/700 only, letterSpacing never set)
display 40/52 w700 hero number | h2 28/40 w700 screen title and Home greeting | h3 22/32 w700 headings | h4 section headers
number 20/28 w700 row values | smallMedium 16/24 w500 row titles, buttons, segments
body 16/26 w400 | small and bodyMedium 14/22 w400 | label 13/20 w500
caption 13/20 w400 dates, helpers, subtitles | unit 13/20 w400 units
Measurements: Persian digits, number first then unit (ValueWithUnit). Units, emails, phones are LTR-isolated (LtrText).

## 4. Spacing and shape
- 4 px grid. Page horizontal padding 20. Section gap 32. Header to group 8.
- Row: min height 64, padding 16 x 12. Tap target at least 56.
- Radii: 12 controls and icon tiles, 16 cards and groups, 999 pills, chips and avatars. Nothing else.
- Content must end above the nav bar.
- Framed surface: tokens.surface, 1 px tokens.outline, radius 16, no shadow. AppCard and AppListGroup both use it.

## 5. Components (design_system/components)
- AppListGroup + AppListRow: any list.
- Icon tile: fixed 40 px square, radius 12, tokens.surfaceElevated fill + 1 px tokens.outline. Icon is Material outlined, 20 px, tokens.textMuted. Active or selected: tokens.primarySoft fill, tokens.primary icon. It is the only allowed icon container and its size never varies.
- Row layout: tile at the start, title (smallMedium) with optional subtitle (caption) beside it, value (number + unit) or chevron at the end. Within one AppListGroup either all rows have a tile or none do.
- StatusChip: pill, radius 999, 1 px tokens.outline, height 24, StatusDot plus the status word in caption. It reuses StatusDot.
- AppSectionHeader: h4 title, optional mint text action at the end (for example see all). Replaces the tiny label.
- Sparkline (optional on Metrics rows): 1.5 px tokens.primary line, 48 x 20, no axes, no fill.
- AppSegmented (ranges, small filters), ValueWithUnit, LtrText, AppCard (one per screen at most).
- AppButton: at most one full-width mint primary per screen. Secondary actions are text buttons below it, never side by side with it.
- No icon that only repeats the label next to it.

## 6. Screen anatomy
- Title: h2 at the start edge, no divider below the app bar, no subtitle unless it carries information.
- Home: greeting (h2), Jalali date (caption), today card (AppCard: label, hero number, one mint add action), Latest values (AppSectionHeader + AppListGroup; each row: tile, name, ValueWithUnit, StatusChip), then AI entry row and sync row in a second AppListGroup. No gauges, rings or arcs on Home.
- Lists: header, group, 32 gap, next header.
- Detail and form screens: one framed group per topic, field label inside its row, no card inside a card, one full-width mint button, secondary actions as text buttons below.
- Connected devices: rows with tile and StatusChip. No pills inside cards.
- Empty state: 48 px icon in tokens.textSubtle, one short sentence, at most two suggestion chips (pill, 1 px tokens.outline) or one action.
- Metric detail: hero value, segmented range, chart card, history as ONE AppListGroup per day (rows with time and value).

## 7. Motion
200 ms easeOut via AppMotion.durationOf. No repeating or looping animations (they hang pumpAndSettle). No staggered list animations. No spinners that never end (use the static loading text).

## 8. Copy
Short, calm, Persian, no exclamation marks. Never interpret health data.

## 9. Forbidden
Mint-filled large cards, gradient or glass surfaces, shadows, every item in its own bordered card, any icon container other than the standard icon tile, circles behind icons, mixed tile and no-tile rows in one group, mixed radii, a second accent, logo or app name repeated inside screens, Latin digits or Gregorian dates, fixed-ratio grids that overflow, spinners that never end, gauges and rings on list screens, coral for health status, gold, side-by-side Cancel and Save buttons, a second mint button on one screen, a divider under the app bar.