# Design system: tokens, components, accessibility

Bundled reference for `design-master`. Loaded when defining tokens or building a component; not loaded for every design task.

## Contents

  - [2.1 DESIGN TOKENS: THE SOURCE OF TRUTH](#21-design-tokens-the-source-of-truth)
  - [2.2 COMPONENT DESIGN RULES](#22-component-design-rules)
  - [2.3 ACCESSIBILITY IS NOT A FEATURE — IT'S THE BASELINE](#23-accessibility-is-not-a-feature--its-the-baseline)

---

### 2.1 DESIGN TOKENS: THE SOURCE OF TRUTH

Every value in your design must be a token. No hardcoded values in components. Tokens are organized in three tiers:

**Tier 1 — Primitive tokens** (raw values, no meaning):

```css
--color-blue-500: #3b82f6;
--color-slate-900: #0f172a;
--space-4: 1rem;
--font-size-base: 1rem;
--radius-md: 0.5rem;
```

**Tier 2 — Semantic tokens** (purpose-mapped, enables theming):

```css
--color-bg-primary: var(--color-slate-900); /* dark theme */
--color-bg-surface: var(--color-slate-800);
--color-text-primary: rgba(255, 255, 255, 0.87);
--color-text-secondary: rgba(255, 255, 255, 0.6);
--color-action-primary: var(--color-blue-400);
--color-action-primary-hover: var(--color-blue-300);
--color-border-default: var(--color-slate-700);
--color-border-focus: var(--color-blue-400);
--color-status-error: var(--color-red-400);
--color-status-success: var(--color-green-400);
--space-section: var(--space-16);
--space-component: var(--space-4);
--font-heading: 'Your Display Font', serif;
--font-body: 'Your Body Font', sans-serif;
```

**Tier 3 — Component tokens** (component-specific):

```css
--button-bg: var(--color-action-primary);
--button-bg-hover: var(--color-action-primary-hover);
--button-text: var(--color-text-on-primary);
--button-radius: var(--radius-md);
--button-padding-x: var(--space-6);
--button-padding-y: var(--space-3);
--card-bg: var(--color-bg-surface);
--card-padding: var(--space-6);
--card-radius: var(--radius-lg);
--card-border: 1px solid var(--color-border-default);
```

**Naming convention:** `--{category}-{concept}-{property}-{variant}-{state}`

Use kebab-case. Use semantic names, not visual names (`--color-action-primary` not `--color-blue`). Every token should be self-documenting — a developer reading the name should understand its purpose without looking it up.

### 2.2 COMPONENT DESIGN RULES

**Every interactive element needs 6 states:**

1. **Default** — resting state
2. **Hover** — cursor over (desktop only; never rely on hover for functionality)
3. **Active/Pressed** — being clicked/tapped
4. **Focus** — keyboard navigation (visible outline, ≥2px, ≥3:1 contrast)
5. **Disabled** — not interactive (40-50% opacity, `cursor: not-allowed`, `aria-disabled="true"`)
6. **Loading** — processing (spinner or skeleton, never frozen UI)

Missing states is one of the most reliable signals of AI-generated design. A button without a focus state is an accessibility failure. A form without error states is a UX failure. Design all states or the component is incomplete.

**Button hierarchy (exactly 3 levels + 1 destructive variant):**

| Level          | Visual treatment              | Use                                                                    |
| -------------- | ----------------------------- | ---------------------------------------------------------------------- |
| Primary        | Filled/solid with brand color | One per logical section. The thing you most want users to do.          |
| Secondary      | Outlined or light fill        | Supporting actions. "Cancel," "Learn more," secondary options.         |
| Tertiary/Ghost | Text-only, no background      | Low-emphasis actions. "Skip," "Maybe later," utility links.            |
| Destructive    | Red-toned, filled or outlined | "Delete," "Remove," irreversible actions. Always require confirmation. |

**Primary buttons are singular.** If a screen has three filled blue buttons of equal prominence, you have no hierarchy. Limit to one primary button per visible area. Multiple equals = no hierarchy = cognitive load.

**Button sizing:**

Touch targets must be **≥44×44px** (Apple/WCAG AAA recommendation, minimum 24×24px for AA). Material Design uses 48×48dp. The horizontal-to-vertical padding ratio should be approximately **2:1** (16px vertical → 32px horizontal). All button dimensions must sit on the 4/8px grid.

**Form design:**

- Single-column layout. Multi-column forms are slower. CXL research: single-column completed **15.4 seconds faster**.
- Labels above inputs (top-aligned), never inside as placeholder text (placeholders disappear, have poor contrast, and cause accessibility failures).
- Input height: 40–44px desktop, 48px+ mobile (prevents iOS zoom on focus when font is <16px).
- Field width should indicate expected input length (zip code field shorter than address field).
- Error messages: inline, next to the field, using red + icon + descriptive text. Never color alone.
- Validate on blur (when the field loses focus), not on submit. This catches errors early without interrupting typing.
- Group related fields visually. Shipping address fields together, payment fields together, with 24–32px between groups.

**Card design:**

- Padding: 16–24px (on the 8px grid)
- Consistent border-radius within and across all cards
- Don't combine shadows AND borders on the same card. Pick one: borders on white backgrounds, shadows on colored backgrounds.
- Shadow scale: 3–5 elevation levels. Never exceed ~25-30% opacity. Use consistent direction (single light source, usually top-left or directly above).
- Cards that are clickable: apply hover state to the entire card, not just internal elements. Use `cursor: pointer` and a subtle elevation or border change.

**Navigation:**

- Mobile: visible tab bar with **3–5 items** beats hamburger menu. Bottom navigation preferred (60% of users operate phones one-handed).
- Desktop: horizontal nav with ≤7 top-level items. If more, use organized dropdowns.
- Active state must be clearly distinguishable from inactive (not just a subtle color shift — use weight change, underline, background highlight, or indicator).
- Never hide critical navigation behind interactions (hover-only dropdowns, icon-only nav without labels).

**Modals and overlays:**

- Reserve for: confirmations of destructive actions, critical alerts, short focused tasks (login, quick edit). Never for: complex multi-step forms, general information, or anything the user didn't explicitly trigger.
- Max width: 480–640px (small), 800px (large). Never full-screen on desktop (that's a new page, not a modal).
- Overlay: `rgba(0, 0, 0, 0.5–0.7)` — dark enough to clearly separate modal from background, not so dark that context is lost.
- Must trap focus inside modal, close on Escape key press, return focus to trigger element on close.
- Must have `role="dialog"`, `aria-modal="true"`, and `aria-labelledby` pointing to the modal title.

### 2.3 ACCESSIBILITY IS NOT A FEATURE — IT'S THE BASELINE

Every design you produce must meet WCAG 2.2 AA as an absolute minimum. This is not optional, it's not a "nice to have," and it's not something to "add later." Non-accessible design is broken design.

**The complete accessibility checklist:**

**Color & Contrast:**

- All text meets 4.5:1 (normal) or 3:1 (large) contrast ratio
- UI components and icons meet 3:1
- Information is never conveyed by color alone (always pair with icons, text, or patterns)
- Dark mode contrast rechecked independently

**Typography & Text:**

- Content survives user overrides: line-height to 1.5×, paragraph spacing to 2×, letter-spacing to 0.12em, word-spacing to 0.16em
- Text resizes to 200% without content loss
- Content reflows at 320px CSS width without horizontal scrolling

**Interaction:**

- All interactive elements have visible focus indicators (≥2px outline, ≥3:1 contrast)
- Touch targets are ≥44×44px (≥24×24px absolute minimum)
- Adjacent targets have sufficient spacing (24px circle test)
- No functionality depends on hover (mobile has no hover)
- Keyboard navigation works for every interactive element (Tab, Enter, Escape, Arrow keys as appropriate)

**Motion:**

- No more than 3 flashes per second
- All auto-playing animation >5s has pause/stop controls
- `prefers-reduced-motion` respected: disable or minimize all animations
- No parallax or motion that can trigger vestibular disorders without user opt-in

**Structure:**

- One H1 per page, headings in logical descending order (H1→H2→H3, no skipping)
- DOM order matches visual order
- All images have alt text (decorative images: `alt=""`)
- Form inputs have associated labels (`<label for="">` or `aria-label`)
- Error states are announced to screen readers (`role="alert"` or `aria-live="polite"`)
- Modal focus trapping and restoration

---
