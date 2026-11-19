---
name: Tonal Indigo Expressive
colors:
  surface: '#131318'
  surface-dim: '#131318'
  surface-bright: '#39393e'
  surface-container-lowest: '#0E0E13'
  surface-container-low: '#1B1B22'
  surface-container: '#201F28'
  surface-container-high: '#2A2933'
  surface-container-highest: '#353440'
  on-surface: '#E4E1EC'
  on-surface-variant: '#C7C5D0'
  inverse-surface: '#e4e1e8'
  inverse-on-surface: '#303035'
  outline: '#918f9e'
  outline-variant: '#464552'
  surface-tint: '#c4c0ff'
  primary: '#c4c0ff'
  on-primary: '#26168f'
  primary-container: '#483FB0'
  on-primary-container: '#E3DFFF'
  inverse-primary: '#564ebf'
  secondary: '#c7c1ee'
  on-secondary: '#302c4f'
  secondary-container: '#464267'
  on-secondary-container: '#b6b0db'
  tertiary: '#fab97b'
  on-tertiary: '#4a2800'
  tertiary-container: '#be854b'
  on-tertiary-container: '#412200'
  error: '#FFB4AB'
  on-error: '#690005'
  error-container: '#93000A'
  on-error-container: '#ffdad6'
  primary-fixed: '#e3dfff'
  primary-fixed-dim: '#c4c0ff'
  on-primary-fixed: '#120068'
  on-primary-fixed-variant: '#3e34a6'
  secondary-fixed: '#e4dfff'
  secondary-fixed-dim: '#c7c1ee'
  on-secondary-fixed: '#1b1739'
  on-secondary-fixed-variant: '#464267'
  tertiary-fixed: '#ffdcbf'
  tertiary-fixed-dim: '#fab97b'
  on-tertiary-fixed: '#2d1600'
  on-tertiary-fixed-variant: '#683c07'
  background: '#131318'
  on-background: '#e4e1e8'
  surface-variant: '#35343a'
typography:
  headline-lg:
    fontFamily: Roboto Flex
    fontSize: 32px
    fontWeight: '600'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Roboto Flex
    fontSize: 26px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Roboto Flex
    fontSize: 22px
    fontWeight: '500'
    lineHeight: 28px
  title-lg:
    fontFamily: Roboto Flex
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
    letterSpacing: 0em
  title-md:
    fontFamily: Roboto Flex
    fontSize: 16px
    fontWeight: '500'
    lineHeight: 24px
    letterSpacing: 0.01em
  body-lg:
    fontFamily: Roboto Flex
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
    letterSpacing: 0.01em
  body-md:
    fontFamily: Roboto Flex
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
    letterSpacing: 0.02em
  body-sm:
    fontFamily: Roboto Flex
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
    letterSpacing: 0.02em
  label-lg:
    fontFamily: Roboto Flex
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.01em
  label-md:
    fontFamily: Roboto Flex
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
    letterSpacing: 0.04em
  label-sm:
    fontFamily: Roboto Flex
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 16px
    letterSpacing: 0.05em
rounded:
  sm: 0.5rem
  DEFAULT: 1rem
  md: 1.5rem
  lg: 2rem
  xl: 3rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-tablet: 1.5rem
  margin: 1rem
  margin-tablet: 2rem
  margin-desktop: 3rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

The design system embraces the expressive evolution of Google's Material 3 design philosophy, tailored for a focused, high-precision utility application. Its character balances functional clarity with tactile modern aesthetics: purposeful whitespace, organic rounded geometries, and rich tonal depth rather than stark borders.

Targeting music collectors, audiophiles, and Android power users who curate personal media libraries, the emotional tone is calm, tactile, and dependable. The interface steps back to showcase rich album artwork while offering instant readability for metadata dense workflows. Visual hierarchy relies on tonal surface tiers, dynamic primary accents, and responsive tactile press states that feel natively integrated into modern Android platforms.

## Colors

The palette is rooted in deep violet-indigo tonal dynamics with a dark-first baseline, mirroring high-end media and audio tools. 

- **Primary (`#7972E4`)**: A vibrant, expressive periwinkle-violet providing focus on primary calls to action, selected navigation states, active chips, and progress bars.
- **Secondary (`#C6C0EC`)**: A low-saturation lavender tone used for contextual action buttons, secondary selections, and segmented pill indicators.
- **Tertiary (`#F3B375`)**: A warm, golden amber used sparingly for alerts, metadata anomalies, unsaved indicators, or media enrichment tags (such as LRCLIB/iTunes auto-fill badges).
- **Neutral (`#131318`)**: Deep obsidian base surface with blue-violet undertones, eliminating absolute blacks in favor of ambient tonal luminance layers.

Surface nesting follows Material 3 container tokens (`surface-container-low` to `surface-container-highest`) to structure parent-child visual relationships without arbitrary dividers.

## Typography

The typographic hierarchy uses `Roboto Flex` across all levels to deliver systemic cohesion and tabular legibility vital for metadata grids, file sizes, and track counters.

- **Headlines**: Compact, confident, and clean. Headlines establish section context in views like Batch Editor counts and App Bars without encroaching on content.
- **Titles**: Serve song titles, modal headers, and form groupings with medium-to-semibold weights that stand out distinctly against dimmed secondary artist tags.
- **Body**: Built with open counterforms to ensure high legibility of dense path strings, metadata fields, and lyrics text blocks.
- **Labels**: Slightly expanded letter spacing on small tokens ensures quick scanning on buttons, filter chips, and floating badge counters.

## Layout & Spacing

Layout adheres to an 8dp (0.5rem base) spatial grid rhythm with a 4dp baseline subgrid for fine alignments like icons and badges.

- **Mobile (<600dp)**: Single-column fluid view with `1rem` outer canvas padding. Lists prioritize full-width tap targets with internal card padding of `0.75rem` to `1rem`. Action anchors are fixed to the bottom thumb zone with standard safe-area insets.
- **Tablet (600dp - 1024dp)**: Expands to a multi-column responsive grid or a split Master-Detail view (Track list on the left 40%, Tag Editor panel on the right 60%) utilizing `1.5rem` gutters and outer margins.
- **Density**: Media library tables utilize tight vertical padding (`space-sm`) to maximize visible items per viewport, while editing form views employ `space-md` gaps to prevent accidental touch overlap.

## Elevation & Depth

Visual depth follows the Material 3 tonal elevation model, where surface lightness indicates proximity and focus instead of heavy drop shadows:

- **Level 0 (Background)**: `#131318` - Canvas base surface hosting main scroll containers.
- **Level 1 (Cards & Rows)**: `surface-container-low` (`#1B1B22`) - Track list items, inactive input fields, and flat structural panels.
- **Level 2 (Interactive Modules)**: `surface-container` (`#201F28`) - Album art containers, batch control panels, and active card segments.
- **Level 3 (Modals & Menus)**: `surface-container-high` (`#2A2933`) - Context menus, bottom sheets, and floating filter chips, paired with an ambient tinted shadow (`box-shadow: 0 8px 24px -4px rgba(10, 8, 20, 0.45)`).
- **Level 4 (Floating Overlays)**: `surface-container-highest` (`#353440`) - Sticky top app bars in scrolled state, FABs, and active tooltips.

Separators are strictly tonal; standard 1px lines are avoided in favor of surface stepping and `outline-variant` boundaries at 40% opacity when necessary.

## Shapes

The shape system utilizes expressive, large-radius geometry characteristic of contemporary Material 3:

- **Full Pill (`9999px`)**: Primary action buttons, floating bottom sheets' drag handles, search bars, and segment pills.
- **Extra Large (`1.75rem` / `28px`)**: Album artwork corners, Batch Editor master control groups, and Bottom Sheet containers.
- **Large (`1rem` / `16px`)**: Text input containers, track group cards, and lyrics expansion accordions.
- **Medium (`0.75rem` / `12px`)**: Embedded thumbnail frames and multi-selection checkboxes.

Inputs and surface cards feature soft exterior curvatures while inner elements scale down proportionately, preserving concentric edge alignment.

## Components

### Buttons & Action Bars
- **Primary Buttons**: Fully rounded pill shapes (`border-radius: 9999px`) styled with `primary` background and `on-primary` text/icons. Height is 48px to satisfy accessible touch zones.
- **Secondary / Tonal Buttons**: Formed with `secondary_container` tone and `on_secondary_container` text for secondary operations like "Fetch Lyrics" or "Rename File".
- **Bottom Action Bar**: Fixed or floating dock utilizing `surface-container-high` with pill-shaped elevated buttons, maintaining an ergonomic tap area directly within thumb reach.

### Form Inputs
- **Outlined / Filled M3 Style**: Filled variant using `surface-container-highest` background with bottom-line transition to `primary` on focus. No harsh rectangular outlines.
- **Floating Labels**: Scale down to `label-sm` in `primary` color when focused.
- **Clear Buttons**: Trailing subtle icon toggles allow instant wiping of metadata fields.

### Album Art Module
- High-elevation square wrapper using `rounded-3xl` (`28px`), encased in an ambient glow derived from the current cover palette.
- Overlay scrim with a centered pill-shaped button group for "Search Web" and "Pick from Gallery" actions upon tap.

### List Items & Multi-Select
- Individual track items display a 48x48 thumbnail with `rounded-md` (8px) corners, headline title, and muted subtext.
- In selection mode, circular animated checkboxes appear on the leading edge with `primary` fill and smooth scale-in transitions.
- Selected state turns the track row's container to `surface-container-high`.

### Chips & Navigation
- Category pills (`Tracks`, `Albums`, `Artists`, `Folders`) use pill filters: inactive chips feature `surface-container` with subtle outlines, active chips fill with `primary-container` and `on-primary-container` label text.