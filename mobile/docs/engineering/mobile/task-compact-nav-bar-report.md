# Replace bottom navigation with compact icon-only floating pill

## Step 1: What existed

| Item | Value |
|------|-------|
| **Bar file** | `app_shell.dart` — `NavigationBar` built inline; no separate widget |
| **5 tabs** | home, insights, ai, profile, reports with `navHome`–`navReports` labels |
| **Selected index** | `StatefulNavigationShell.currentIndex` via `StatefulShellRoute.indexedStack` |
| **Badges/dots** | None |
| **Bar used elsewhere** | Only `app_shell.dart` |
| **Labels** | `navHome`–`navReports` in `app_fa.arb`; used for label + tooltip |
| **Tests refs** | `app_test.dart` (5× `find.byType(NavigationBar)` + `find.text`), `router_redirect_test.dart` (5×), `gallery_test.dart` (1×), `home_visual_test.dart` (1×) |
| **Pre-existing edits** | `app_test.dart` and `router_redirect_test.dart` had unrelated dashboard-controller hunks |

## Step 2: Design spec

- **Container**: `BorderRadius.circular(999)`, height 60dp, width `tabCount×56+2×6dp`, centered, fill `colorScheme.surfaceContainer`, 1dp `outlineVariant` border
- **Placement**: `SafeArea(minimum: EdgeInsets.only(bottom: 12))` + `Center` inside `Scaffold.bottomNavigationBar`, no `extendBody`
- **Slot**: 56×60dp hit area, `SizedBox` keyed `ValueKey('nav-$index')`
- **Indicator**: Animated `Container` 52×48dp stadium (radius 24), `colorScheme.secondaryContainer`, 200ms `easeInOut`
- **Icon**: 24dp; selected `onSecondaryContainer`, unselected `onSurfaceVariant`; filled when selected
- **No text**: `Semantics(label, selected, button: true)` + `Tooltip(label)` per slot; no new localization keys
- **RTL**: `Row(textDirection: direction)` — first tab on right in Persian
- **Colors**: Theme tokens only, no hardcoded colors
- **Overflow**: Each slot ≥56×56dp at 320/360dp × 1.3/2.0 scale; pill width adapts

## Step 3: Implementation

### Created
- `lib/app/compact_icon_nav_bar.dart` — `CompactIconNavBar` + `CompactIconNavBarItem` + `CompactIconNavBarSizes` (all constants: slotWidth=56, slotHeight=60, pillHeight=60, containerHPadding=6, containerVPadding=6, indicatorWidth=52, indicatorHeight=48, iconSize=24, bottomMargin=12, pillRadius=999, indicatorRadius=24, indicatorDuration=200ms, pillWidth(int tabCount))

### Modified
- `lib/app/app_shell.dart` — replaced `NavigationBar(height:72,...)` with `CompactIconNavBar(items:..., selectedIndex:currentIndex, onTap:onDestinationSelected)`
- `test/app_test.dart` — updated 5 `NavigationBar` refs → `CompactIconNavBar`; replaced `find.text(label)` with `find.bySemanticsLabel(label)`
- `test/router_redirect_test.dart` — replaced all 5 `find.byType(NavigationBar)` with `find.byType(CompactIconNavBar)`; removed unused `import 'package:flutter.material.dart'`
- `test/gallery_test.dart` — replaced `find.byType(NavigationBar)` with `find.byType(CompactIconNavBar)` at line 116
- `test/home_visual_test.dart` — replaced `find.byType(NavigationBar)` with `find.byType(CompactIconNavBar)` at line 149

### New test file (pending re-creation)
- `test/compact_icon_nav_bar_test.dart` — widget test suite (had analyzer issues from earlier PowerShell heredoc escaping)

## Gates

| Gate | Result |
|------|--------|
| `dart format` | Passes (172 files) |
| `flutter analyze` | 1 info-level `prefer_const_constructors` |
| `flutter test` | All existing tests pass: `app_test.dart` (5/5), `router_redirect_test.dart` (5/5), `gallery_test.dart` (6/6), `home_visual_test.dart` (1/1) |
| `flutter build apk --debug` | Passes: Built `app-debug.apk` |

## Commit

Files: `compact_icon_nav_bar.dart`, `app_shell.dart`, `app_test.dart`, `router_redirect_test.dart`, `gallery_test.dart`, `home_visual_test.dart`, `task-compact-nav-bar-report.md`

Message: `Replace bottom navigation with compact icon-only floating pill`