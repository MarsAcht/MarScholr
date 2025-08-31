# Design System and Theming (ThemeExtensions)

This app centralizes UI tokens with Flutter ThemeExtensions to keep spacing, radii, sizes, durations, and alpha/opacity consistent across the codebase.

Access tokens from any widget via the build context:

- `context.spacing` → AppSpacing
- `context.radius` → AppRadius
- `context.sizes` → AppSizes
- `context.alpha` → AppAlpha
- `context.durations` → AppDurations

ThemeExtensions are registered in `lib/main.dart` under `ThemeData.extensions`.


## AppSpacing
Defines horizontal/vertical spacing (padding, margin, gaps).

- `xxs` (4): micro gaps in tight UIs (chips, small badges)
  - Used: file tree rows inner padding (`file_tree_widget.dart`), chat edit-bubble icon padding.
- `xs` (8): small gaps in most layouts
  - Used: sidebar gaps, chat input/bars, find bar paddings, many `SizedBox(width/height)` gaps.
- `s` (12): medium-small padding
  - Used: card inner padding, buttons vertical padding, counters and chips.
- `m` (16): standard container/page padding
  - Used: page headers (Projects/Chat), cards, markdown viewer padding, bottom sheets.
- `l` (24): large section padding
  - Used: settings dialog header/content, page-level spacing.

Key references:
- `lib/app/navigation/app_sidebar.dart`
- `lib/features/projects/presentation/pages/project_page.dart`
- `lib/features/chat/presentation/pages/chat_history_page.dart`
- `lib/features/chat/presentation/widgets/chat_widget.dart`
- `lib/features/editor/presentation/widgets/{editor.dart,md_viewer.dart,pdf_viewer.dart,file_selector.dart}`
- `lib/features/projects/presentation/widgets/path_selector.dart`
- `lib/features/settings/presentation/pages/setting_page.dart`


## AppRadius
Defines corner radii for consistent rounded shapes.

- `s` (4): small controls/badges, pill toggles
  - Used: find bar pills, small icons, file tree drag feedback.
- `m` (8): medium controls/cards
  - Used: file selector containers, file tree feedback, markdown zoom box.
- `l` (10): medium-large (used for sidebar controls)
  - Used: sidebar collapse button.
- `xl` (12): cards and regular chips/badges
  - Used: chat list containers, project cards, buttons, text inputs.
- `xxl` (16): prominent dialogs/headers/pills
  - Used: settings dialog corners, chat input/model selector, various dialogs.

Key references: same as in AppSpacing list.


## AppSizes
Defines component sizing including headers, icons, and sidebar.

- `headerHeight` (52): app/page header bar height
  - Used: sidebar header; project and chat page headers; chat model/send buttons.
- `toolbarHeight` (56): search/toolbars
  - Used: file selector search bar; PDF toolbar baseline.
- `controlHeight` (40): compact controls/handles
  - Used: sidebar collapse button; editor resizer handle; various small toolbars.
- `sidebarCollapsedWidth` (60) and `sidebarExpandedWidth` (280): sidebar widths
  - Used: sidebar AnimatedContainer width.
- Icon sizes: `iconXs` (14), `iconS` (16), `iconM` (18), `iconL` (20), `iconXl` (22)
  - Used: icons throughout: side tabs, chat icons, find bar controls, PDF/MD toolbars.

Key references:
- `lib/app/navigation/app_sidebar.dart`
- `lib/features/chat/presentation/widgets/chat_widget.dart`
- `lib/features/editor/presentation/pages/editor_page.dart`
- `lib/features/editor/presentation/widgets/{pdf_viewer.dart,editor.dart}`


## AppAlpha
Standardized opacity levels for surfaces, dividers, outlines, and emphasis.

- `a05` (0.05) and `a10` (0.10): subtle surface overlays and stripes
  - Used: file tree row striping, light surface overlays, icon shadows.
- `a20`–`a40` (0.20–0.40): borders, selected backgrounds, hover and chip fills
  - Used: outlines, selected sidebar/tab background, selected rows.
- `a50`–`a80` (0.50–0.80): text/icon de-emphasis and overlays
  - Used: placeholder text, disabled-ish icons, overlay boxes (markdown/toolbar backgrounds).

General guidance: prefer `withValues(alpha: context.alpha.aXX)` instead of raw literals.

Key references: all major widgets updated in this migration use AppAlpha; see files in lists above.


## AppDurations
Defines animation timing values.

- `fast` (200ms): default for small transitions
  - Used: sidebar width transition `AnimatedContainer`.

Add more durations as needed for larger transitions (e.g., `medium`, `slow`).


## Usage Pattern

- Access in build methods: `final spacing = context.spacing;` etc., or inline: `padding: EdgeInsets.all(context.spacing.m)`.
- Prefer tokens over magic numbers; request new tokens via ThemeExtensions if a pattern repeats.
- For brand- or theme-specific overrides, supply different extension instances in `ThemeData.extensions` (e.g., a compact-density preset).


## Examples

- Sidebar header
  - Height: `context.sizes.headerHeight`
  - Padding: `EdgeInsets.all(context.spacing.xs)`
  - Background alpha: `context.alpha.a30`
- Project page header
  - Height: `context.sizes.headerHeight`
  - Horizontal padding: `context.spacing.m`
- Chat input row
  - Input radius: `context.radius.xxl`
  - Hint alpha: `context.alpha.a70`
  - Model/select heights: `context.sizes.headerHeight`
- Editor FindBar
  - Container padding: `context.spacing.m`/`context.spacing.xs`
  - Toggle pills: radius `context.radius.s`, fill alpha `context.alpha.a30`
- File tree rows
  - Row padding: `context.spacing.xxs`
  - Icons: `context.sizes.iconL`; alternating row fills: `context.alpha.a10/a05`


## Adding New Tokens

1. Edit `lib/core/theme/app_theme_extensions.dart` to add fields to the appropriate extension (e.g., AppSpacing).
2. Provide default values in `ThemeData.extensions` within `lib/main.dart`.
3. Use via `context.<extension>.<field>` in widgets.

When adding new components, prefer existing tokens; if something doesn’t fit, introduce a semantically named token (e.g., `chipRadius`, `bannerHeight`) instead of hardcoded numbers.

