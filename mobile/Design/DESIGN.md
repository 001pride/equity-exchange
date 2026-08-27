---
name: Savanna Pulse
colors:
  surface: '#141312'
  surface-dim: '#141312'
  surface-bright: '#3a3938'
  surface-container-lowest: '#0f0e0d'
  surface-container-low: '#1c1b1a'
  surface-container: '#201f1e'
  surface-container-high: '#2b2a29'
  surface-container-highest: '#363433'
  on-surface: '#e6e2df'
  on-surface-variant: '#dac2ae'
  inverse-surface: '#e6e2df'
  inverse-on-surface: '#31302f'
  outline: '#a28d7a'
  outline-variant: '#544434'
  surface-tint: '#ffb86b'
  primary: '#ffc68b'
  on-primary: '#492900'
  primary-container: '#ff9f1c'
  on-primary-container: '#683c00'
  inverse-primary: '#895100'
  secondary: '#4fdbcc'
  on-secondary: '#003732'
  secondary-container: '#00b1a3'
  on-secondary-container: '#003d37'
  tertiary: '#a2e275'
  on-tertiary: '#163800'
  tertiary-container: '#87c65d'
  on-tertiary-container: '#235100'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#ffdcbc'
  primary-fixed-dim: '#ffb86b'
  on-primary-fixed: '#2c1700'
  on-primary-fixed-variant: '#683d00'
  secondary-fixed: '#70f8e8'
  secondary-fixed-dim: '#4fdbcc'
  on-secondary-fixed: '#00201d'
  on-secondary-fixed-variant: '#005049'
  tertiary-fixed: '#b3f585'
  tertiary-fixed-dim: '#98d86c'
  on-tertiary-fixed: '#0a2100'
  on-tertiary-fixed-variant: '#235100'
  background: '#141312'
  on-background: '#e6e2df'
  surface-variant: '#363433'
typography:
  display-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 48px
    fontWeight: '700'
    lineHeight: 56px
    letterSpacing: -0.02em
  display-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  body-lg:
    fontFamily: Be Vietnam Pro
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
  body-md:
    fontFamily: Be Vietnam Pro
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  label-sm:
    fontFamily: Be Vietnam Pro
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.05em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 8px
  container-margin-mobile: 20px
  container-margin-desktop: 40px
  gutter: 16px
  section-gap: 48px
---

## Brand & Style

The design system is a premium, vibrant interpretation of African-inspired aesthetics tailored for a modern stock trading experience. It balances financial precision with a warm, culturally-rich atmosphere.

The design style is **Modern/Tactile**, merging clean layouts with organic visual elements. The interface uses a "warm-dark" foundation to avoid the coldness of pure black, creating a comfortable environment for long trading sessions. Backgrounds are energized with fluid, organic gradient shapes that mimic the natural flow of landscapes and textile patterns, providing a sense of movement and growth essential for an investment platform.

## Colors

This design system utilizes a "Warm Charcoal" palette instead of pure black to maintain a premium and accessible feel.

*   **Primary (Sunset Orange):** Used for primary actions and highlights. It represents energy and the horizon.
*   **Secondary (Vibrant Teal):** Used for secondary actions and "Up" market trends. It provides a refreshing contrast to the warm tones.
*   **Tertiary (Earthy Green):** Used for success states and sustainability-focused investment categories.
*   **Background (Charcoal):** A rich `#121110` that provides a deep, warm base.
*   **Accents:** Gradients should transition from `#FF9F1C` to `#F25C05` to create a "Sunset" effect.

## Typography

The typography strategy prioritizes readability and friendliness. **Plus Jakarta Sans** is used for headlines to provide a modern, slightly rounded geometric feel that echoes contemporary African digital design. **Be Vietnam Pro** is selected for body text and data for its exceptional clarity and warm, approachable letterforms.

For financial data and stock tickers, use **Medium** weights to ensure legibility against the dark background. Large display sizes should use tighter letter spacing to create a high-fashion, editorial impact.

## Layout & Spacing

The layout follows a **Fluid Grid** system with generous internal padding to reflect a premium sense of "space."

*   **Mobile:** 4-column grid with 20px side margins.
*   **Desktop:** 12-column grid with a max-width of 1440px.
*   **Rhythm:** Use an 8px linear scale. For financial dashboards, use the 4px "half-step" to keep data-heavy tables compact while maintaining breathing room.

Background accents (blobs) should be positioned at the top-right and bottom-left of the viewport, with `blur(80px)` to ensure they do not distract from the UI foreground.

## Elevation & Depth

Depth is achieved through **Tonal Layering** rather than heavy shadows.

*   **Surface Level 0:** The primary charcoal background.
*   **Surface Level 1:** Cards and containers use a slightly lighter tint (`#1C1B1A`) with a subtle 1px border (`rgba(255, 255, 255, 0.05)`).
*   **Floating Elements:** Modals and tooltips use a soft, large-radius shadow with a hint of the primary orange tint to maintain the warm aesthetic.
*   **Glassmorphism:** Use "Frosted Earth" effects (low-opacity teal or orange overlays with heavy backdrop blur) for top navigation bars to allow the background gradients to peek through.

## Shapes

The shape language is "Organic Geometric."

*   **Corners:** All standard UI containers use a `16px` (rounded-lg) radius to feel accessible and soft.
*   **Interactive Elements:** Buttons use `rounded-xl` (24px) or full pill-shape to encourage interaction.
*   **Background Accents:** Use SVG blobs with varying radii to create a sense of natural, flowing movement. Avoid sharp angles in any illustrative background elements.

## Components

### Buttons
Primary buttons use the Sunset Orange gradient. Text should be high-contrast (Dark Charcoal). Secondary buttons should use the Teal color as an outline or a soft-fill with 10% opacity.

### Cards
Trading cards (holding stock info) use the Level 1 surface. On hover, the border should transition to a subtle Teal glow. Keep charts (sparklines) smooth and organic; avoid jagged edges.

### Inputs
Search and trade inputs use a "Deep Inset" look—slightly darker than the Level 1 surface, with a `2px` focus ring in Primary Orange.

### Chips & Tags
Used for categories like "Tech," "Agriculture," or "Energy." These should be small, pill-shaped, and use high-saturation colors from the landscape palette (e.g., Ochre, Deep Green) with low-opacity backgrounds.

### Additional Elements
*   **Market Indicators:** Use the Earthy Green for positive movement and a warm Sunset Red (not pure red) for negative movement.
*   **Progress Bars:** Use thick, rounded tracks to maintain the tactile, friendly feel.