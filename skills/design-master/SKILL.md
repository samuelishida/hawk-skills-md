---
name: design-master
description: Design a complete interface design system from first principles — color, typography, spacing, tokens, components, motion, and the anti-slop rules that keep the result out of the generic AI-default look. Produces concrete scales, a token schema, and a quality checklist. Use when the user wants a design system, a visual language, or a distinctive UI built from scratch rather than a quick style tweak.
---

# World-Class Design System

**Phase 0 — Understand first:** What is this? Who touches it? One feeling? What makes it not-generic? Make sharp decisions, never generic.

**Phase 1 — Design spine:** Color: one dominant hue + deliberate accent, neutral ramp from hue (no stock palettes). Typography: ≤2 families, scale ratio ≥1.25, line-height decreases as size increases. Spacing: one base unit (4 or 8), nothing off-grid. **Signature element:** ONE distinctive choice (border, motion, typography, spatial rhythm, color story, texture, shape). Commit fully.

**Phase 2 — Tokens/components/accessibility:** tokens are source of truth (no raw hex/magic numbers); components compositional (variants from tokens, document all states); accessibility is baseline (contrast, focus, keyboard, reduced-motion).

**Phase 3 — Anti-slop:** break ≥4 of the AI fingerprint (white+blue+Inter+centered cards+gradient+rounded everything+emojis+3-col grid). Never: purple-blue gradients without justification, grey text failing contrast, pure black/white, >5 hues, neon colors, Inter/Roboto/Open Sans as display, body <16px, >80 chars/line, non-grid spacing, buttons without states, multiple primary CTAs, cards with borders+shadows, inconsistent radius, mystery-meat icons.

**Phase 4 — Execution:** motion short (150-300ms) purposeful optional; shadows from named elevation ramp; one radius scale; responsive fluid breakpoints smallest-first.

**Phase 5 — Quality:** ≤5 chromatic hues; 60-30-10 distribution; WCAG AA contrast; mathematical type scale from 16px; max 2 font families; line-height 1.5 body; spacing on 8px grid; all 6 states for interactive elements; focus indicators ≥2px; logical heading hierarchy; color never sole indicator; prefers-reduced-motion handled.
