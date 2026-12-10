# Glass Squid design system

## Source of truth

The web application defines its design tokens in
`glass-squid-web/assets/design/tokens.css`. The web application imports that file from
`glass-squid-web/assets/css/main.css`. This document describes the current implemented
system. It does not add new visual requirements.

## Color

The primary palette is Ocean Teal, from `--color-primary-50` through
`--color-primary-950`. The application uses teal for links, focus outlines, primary
actions, and selected controls. Warm Sand is the secondary palette. Slate is the
neutral palette for backgrounds, borders, and text.

Semantic tokens are `--color-success`, `--color-warning`, `--color-error`, and
`--color-info`, with matching light background tokens. Light mode uses white and
Slate backgrounds. The optional dark-mode media query changes the main background,
text, and border tokens.

## Spacing and layout

The spacing scale has a 4px base. The available tokens run from `--space-0` through
`--space-24`, covering 0px to 96px. Components use these tokens for padding, gaps,
margins, and section spacing.

Container tokens are `--container-sm` (640px), `--container-md` (768px),
`--container-lg` (1024px), `--container-xl` (1280px), and
`--container-2xl` (1536px). Breakpoint tokens document the corresponding responsive
sizes from 640px through 1536px.

## Typography

The main typeface is Inter, with system sans-serif fallbacks. Code and technical text
use JetBrains Mono with monospace fallbacks. The type scale runs from `--text-xs`
(12px) through `--text-6xl` (60px). The web app uses normal, medium, semibold, and
bold weights, plus tight, snug, normal, and relaxed line heights.

## Base components

The shared UI components are `Button`, `Icon`, `Navbar`, and `Footer` under
`glass-squid-web/components/ui/`. The navbar places the squid icon and Glass Squid
name on the left and links the brand to the home page. The footer provides compliance
links, copyright text, contact access, and the cookie-preference trigger.

Buttons use the shared `Button` component. Icons use the shared `Icon` component.
The global stylesheet provides reset, typography, link, focus, and code styles. Legal
pages use the shared layout and the same token-based colors, spacing, typography,
radii, shadows, and responsive behavior.

## Supporting tokens

The token stylesheet also defines radius, shadow, transition, and z-index scales.
Use token values instead of ad hoc values when extending the current web interface.
