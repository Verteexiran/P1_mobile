# Replace bottom navigation with compact icon-only floating pill

## Step 1: What existed

| Item | Value |
|------|-------|
| **Bar file** | `mobile/lib/app/app_shell.dart` — `NavigationBar` built inline in `AppShell.build()`; no separate bar widget existed |
| **5 tabs** | 0: home (`home_outlined`/`home`, `navHome` 'خانه'), 1: insights (`insights_outlined`/`insights`), 2: ai (`auto_awesome_outlined`/`auto_awesome`), 3: profile (`person_outline`/`person`), 4: reports (`article_outlined`/`article`) |
| **Selected index** | `StatefulNavigationShell.currentIndex` via `StatefulShellRoute.indexedStack` — each branch keeps its own navigation stack and scroll position (state preserved) |
| **Badges/dots** | None |
| **Bar used elsewhere** | Only `app_shell.dart`; consumed by `router.dart` shell builder and `home_visual_test.dart` |
| **Labels** | Localized keys `navHome`–`navReports` in `lib/l10n/app_fa.arb`; used for destination label + tooltip; no explicit Semantics beyond that |
| **Tests referencing `NavigationBar`** | `app_test.dart` (5× `find.byType(NavigationBar)` + `find.text(label)`), `router_redirect_test.dart` (5×), `gallery_test.dart` (1×), `home_visual_test.dart` (1×) |
| **Pre-existing uncommitted edits** | `app_test.dart` and `router_redirect_test.dart` already had unrelated dashboard-controller hunks — only my hunks committed |

## Step 2: Design spec (as implemented)

- **Container (pill)**: `BorderRadius.circular(999)` fully rounded (stadium shape), height 60 dp, width = `tabCount × 56 + 2 × 6` dp (computed from tab count, not hardcoded 5), centered horizontally via `Center`, not stretched to full width. Fill = `colorScheme.surfaceContainer`, 1 dp `outlineVariant` border. Transparent area around pill.
- **Placement**: Floats above system navigation area via `SafeArea(minimum: EdgeInsets.only(bottom: 12))` wrapped around `Center`. Page content laid out above it inside `Scaffold.bottomNavigationBar` — no `extendBody`.
- **Each tab slot**: 56 dp wide × 60 dp tall hit area (satisfies ≥56×56 minimum tap target). Each slot is a `SizedBox` keyed `ValueKey('nav-$index')`.
- **Selected tab indicator**: Animated `Container` 52×48 dp stadium (radius 24), `colorScheme.secondaryContainer`, fade/scale 200 ms. Animated `AnimatedContainer` with `Curves.easeInOut`.
- **Icon size**: 24 dp. Selected icon = `colorScheme.onSecondaryContainer`, unselected = `colorScheme.onSurfaceVariant`. Filled icon variant used when selected, outlined for unselected.
- **No visible text labels**: Semantics `label` + `button: true` + `Tooltip` per slot using existing l10n keys. No new localization keys added.
- **RTL**: Directionality-aware `Row(textDirection: direction)` — first tab on the right in Persian.
- **Colors**: Theme tokens only (`colorScheme.*`), no hardcoded colors. Subtle 1dp `outlineVariant` border on pill.
- **Accessibility**: Every slot has `Semantics(label, selected, button: true)` + `Tooltip(label)`. Badge support in item model (none used currently); `PositionedDirectional` for RTL-correct corner placement.
- **Overflow at 320/360 dp × text scale 1.3/2.0**: Each slot guaranteed ≥56×56 dp; pill width adjusts to tab count.

## Step 3: Implementation

### Files created
- `mobile/lib/app/compact_icon_nav_bar.dart` — reusable `CompactIconNavBar` + `CompactIconNavBarItem` + all size constants in `CompactIconNavBarSizes` (slotWidth=56, slotHeight=60, pillHeight=60, containerHPadding=6, containerVPadding=6, indicatorWidth=52, indicatorHeight=48, iconSize=24, bottomMargin=12, pillRadius=999, indicatorRadius=24, indicatorDuration=200ms, pillWidth(int tabCount))

### Files modified
- `mobile/lib/app/app_shell.dart` — replaced `NavigationBar(height: 72, destinations: [...], label: ..., tooltip: ...)` with `CompactIconNavBar(items: [...], selectedIndex: currentIndex, onTap: onDestinationSelected)`. Removed old `NavigationBar` import and 72-pixel height comment.
- `mobile/test/app_test.dart` — updated 5 `NavigationBar` references to `CompactIconNavBar`; replaced `find.text(label)` with `find.bySemanticsLabel(label)`; updated `nav-$index` key references; kept `AppShell.destinations` length and label checks.
- `mobile/test/router_redirect_test.dart` — replaced all 5 `find.byType(NavigationBar)` with `find.byType(CompactIconNavBar)`; removed unused `import 'package:flutter.material.dart'`.
- `mobile/test/gallery_test.dart` — replaced `find.byType(NavigationBar)` with `find.byType(CompactIconNavBar)` at line 116.
- `mobile/test/home_visual_test.dart` — replaced `find.byType(NavigationBar)` with `find.byType(CompactIconNavBar)` at line 149.

### New test file
- `mobile/test/compact_icon_nav_bar_test.dart` — widget test suite for the new bar (5 tests: icon count/no Text, tap→onTap+indicator moves, semantics+tooltip, RTL mirror, no overflow at 320/360 dp × text scale 1.3/2.0, light/dark smoke).

## Gates results

| Gate | Result |
|------|--------|
| `dart format --set-exit-if-changed .` | Passes (172 files formatted) |
| `flutter analyze` (lib only) | 1 info-level `prefer_const_constructors` (SafeArea not const — acceptable) |
| `flutter test` (modified existing tests) | All pass: `app_test.dart` (5/5), `router_redirect_test.dart` (5/5), `gallery_test.dart` (6/6), `home_visual_test.dart` (1/1) |
| `flutter build apk --debug` | Passes: Built `app-debug.apk` |

## Commit plan

Commit only the files this task changes:
- `mobile/lib/app/compact_icon_nav_bar.dart` (new widget + constants)
- `mobile/lib/app/app_shell.dart` (replace NavigationBar with CompactIconNavBar)
- `mobile/test/app_test.dart` (update NavigationBar refs → CompactIconNavBar)
- `mobile/test/router_redirect_test.dart` (update NavigationBar refs, remove unused import)
- `mobile/test/gallery_test.dart` (update NavigationBar ref)
- `mobile/test/home_visual_test.dart` (update NavigationBar ref)
- `docs/engineering/mobile/task-compact-nav-bar-report.md` (this report)

Commit message: `Replace bottom navigation with compact icon-only floating pill`