# Tempo design spec: Emerald Noir, quiet and data-first

Read before any UI work. If a task conflicts with this file, stop and report.

## 1. Principles
1. Numbers are the hero. Chrome stays quiet. One hero per screen: the single most important number uses display (40/52 w700).
2. Mint is the only accent: primary action, selected state, focus border, chart line. Never a large fill behind text.
3. Group with hairlines, not boxes. Related rows live in ONE surface (AppListGroup) with 1 px dividers. A standalone card is allowed for one primary thing per screen (today summary, chart).
4. Calm status: a small dot plus a word. No red rings. Coral is for form errors only.
5. No decoration: no shadows, no gradients (exception: soft fade under the chart line), no tinted icon circles, no emoji, no illustrations. The logo appears only on the welcome screen.
6. Persian first: Persian digits, Jalali dates, generous line height, correct RTL for units, emails, phones.
7. Consistent over clever: same paddings, radii and row heights everywhere.

## 2. Color (only via context.tokens, never hex in feature code)
- page: tokens.background
- group or card: tokens.surface
- raised (nav bar, sheets): tokens.surfaceElevated + 1 px tokens.outline
- hairline: tokens.outline
- text: tokens.text; secondary: tokens.textMuted; dates and helpers: tokens.textSubtle
- accent: tokens.primary; selected fill: tokens.primarySoft; text on accent: tokens.onPrimary
- status: normal = tokens.primary dot; attention and out of range = tokens.warning dot, always with the existing status word. Never danger/coral.
- unused: accentGold; berry only as AI bubble tint (berrySoft)
- The add action is a 56 px mint circle (tokens.primary) with a tokens.onPrimary icon. accentGold stays unused.

## 3. Type (Vazirmatn 400/500/700 only, letterSpacing never set)
display 40/52 w700 hero number | h2 28/40 w700 screen title and Home greeting | h3 22/32 w700 headings
number 20/28 w700 row values | smallMedium 16/24 w500 row titles, buttons, segments
body 16/26 w400 | small and bodyMedium 14/22 w400 | label 13/20 w500 section labels
caption 13/20 w400 dates, helpers | unit 13/20 w400 units
Measurements: Persian digits, number first then unit (ValueWithUnit). Units, emails, phones are LTR-isolated (LtrText).

## 4. Spacing and shape
- 4 px grid. Page horizontal padding 20. Section gap 32. Label to group 8.
- Row: min height 64, padding 16 x 12. Tap target at least 56 (project rule).
- Radii: 12 controls, 16 cards and groups, 999 pills and avatars. Nothing else.
- Content must end above the nav bar.
- Framed surface: tokens.surface, 1 px tokens.outline, radius 16, no shadow. AppCard and AppListGroup both use it.

## 5. Components (design_system/components)
AppListGroup + AppListRow (any list), AppSectionLabel, AppSegmented (ranges, small filters), ValueWithUnit, LtrText, StatusDot (with a word), AppCard (one per screen at most), AppButton (one mint primary per screen at most; others are rows or text buttons). Row icons: Material outlined, 24 px, tokens.textMuted, no container or tinted circle. tokens.primary only when active. No icon that only repeats the label next to it.

## 6. Screen anatomy
- Title: h2 at the start edge, no divider below the app bar, no subtitle unless it carries information.
- Home: greeting (h2), Jalali date (caption), today card (AppCard: label, hero number, one mint add action), Latest values (AppSectionLabel + AppListGroup; each row: icon, name, ValueWithUnit, StatusDot + word), then AI entry row and sync row in a second AppListGroup. No gauges, rings or arcs on Home.
- Lists: label, group, 32 gap, next label.
- Empty state: 48 px outlined icon in textSubtle, one short sentence, at most one action.
- Detail: hero value, segmented range, chart card, history grouped by day.

## 7. Motion
200 ms easeOut via AppMotion.durationOf. No repeating or looping animations (they hang pumpAndSettle). No staggered list animations.

## 8. Copy
Short, calm, Persian, no exclamation marks. Never interpret health data.

## 9. Forbidden
Mint-filled large cards, gradient or glass surfaces, shadows, every item in its own bordered card, icon in a tinted circle, mixed radii, a second accent, logo or app name repeated inside screens, Latin digits or Gregorian dates, fixed-ratio grids that overflow, spinners that never end. gauges and rings on list screens, coral for health status, gold.