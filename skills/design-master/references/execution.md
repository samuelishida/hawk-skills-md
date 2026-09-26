# Design execution: motion, depth, radius, responsive

Bundled reference for `design-master`. Loaded when specifying motion, elevation, radii or breakpoint behaviour.

## Contents

  - [4.1 MOTION AND ANIMATION](#41-motion-and-animation)
  - [4.2 SHADOW AND DEPTH](#42-shadow-and-depth)
  - [4.3 BORDER-RADIUS SYSTEM](#43-border-radius-system)
  - [4.4 RESPONSIVE BEHAVIOR](#44-responsive-behavior)

---

### 4.1 MOTION AND ANIMATION

Motion is a tool, not a feature. Every animation must serve one of three purposes: **orient** (where am I?), **inform** (what happened?), or **connect** (how does A relate to B?). Animation that exists only to "look cool" adds load time, increases cognitive load, and triggers vestibular issues for ~35% of the population.

**Duration guidelines:**
| Action type | Duration |
|---|---|
| Micro-interactions (hover, toggle, checkbox) | 100–200ms |
| Small component transitions (dropdown, tooltip) | 150–250ms |
| Page/view transitions | 300–500ms |
| Complex orchestrated transitions | 400–700ms |
| Maximum for any single animation | ~700ms |

**Easing guidelines:**

- **ease-out** (`cubic-bezier(0.0, 0.0, 0.2, 1)`) — for user-initiated actions. Starts fast, ends gentle. Feels responsive.
- **ease-in** (`cubic-bezier(0.4, 0.0, 1, 1)`) — for elements exiting. Starts slow, accelerates away.
- **ease-in-out** (`cubic-bezier(0.4, 0.0, 0.2, 1)`) — for position changes and state transitions.
- **Never use `linear`** for movement (feels mechanical and unnatural). Linear is only for continuous rotation (spinners) or opacity fades.

**Stagger animations:** When multiple items enter together (list items, cards), stagger by **20–50ms per item**. This creates the "cascade" effect that feels polished without slowing perception. Total stagger should not exceed ~300ms.

**Always implement `prefers-reduced-motion`:**

```css
@media (prefers-reduced-motion: reduce) {
  *,
  *::before,
  *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
    scroll-behavior: auto !important;
  }
}
```

### 4.2 SHADOW AND DEPTH

Shadows must form a **consistent elevation system** — never one-off values. Define 3–5 levels and use them systematically. Shadows always come from a single, consistent light source (usually top-center or slightly left of center).

**A sample shadow scale:**

```css
--shadow-xs: 0 1px 2px rgba(0, 0, 0, 0.05); /* subtle lift: chips, tags */
--shadow-sm: 0 1px 3px rgba(0, 0, 0, 0.08), 0 1px 2px rgba(0, 0, 0, 0.04); /* cards at rest */
--shadow-md: 0 4px 6px rgba(0, 0, 0, 0.07), 0 2px 4px rgba(0, 0, 0, 0.04); /* cards on hover, dropdowns */
--shadow-lg: 0 10px 15px rgba(0, 0, 0, 0.08), 0 4px 6px rgba(0, 0, 0, 0.04); /* modals, popovers */
--shadow-xl: 0 20px 25px rgba(0, 0, 0, 0.1), 0 8px 10px rgba(0, 0, 0, 0.04); /* floating panels */
```

Use dual shadows (a broader, softer shadow + a tighter, sharper shadow) for more realistic depth. Keep opacity ≤30% for any single shadow layer. In dark mode, replace shadows with surface lightness changes.

### 4.3 BORDER-RADIUS SYSTEM

Choose **one** border-radius philosophy and apply it everywhere:

| Philosophy       | Values                                       | Personality                     |
| ---------------- | -------------------------------------------- | ------------------------------- |
| Sharp            | 0px everywhere                               | Brutalist, technical, editorial |
| Slightly rounded | 4px or 6px                                   | Professional, mature, subtle    |
| Rounded          | 8px base, 12–16px containers                 | Friendly, modern, approachable  |
| Pill/full-round  | `height/2` on buttons, 16–24px on containers | Playful, soft, consumer-app     |

The radius of a child element should be **parent radius minus the padding between them**. If a card has 16px radius and 16px padding, contained elements use 8px radius. Nested radius should decrease, never increase.

Never mix philosophies. If your buttons are pills (`border-radius: 999px`), your input fields should also have significant rounding. If your cards are sharp (0px), your buttons should not be pills.

### 4.4 RESPONSIVE BEHAVIOR

Design for three breakpoints as a minimum. Each breakpoint is not just a layout change — it's a re-evaluation of hierarchy, density, and interaction patterns.

**Mobile (< 640px):**

- Single column. Stacked layout.
- Touch targets ≥48px.
- Body text ≥16px.
- Bottom-anchored primary actions.
- Simplified navigation (tab bar or hamburger with label).
- Reduced section spacing (60–75% of desktop).
- No hover-dependent interactions.

**Tablet (640–1024px):**

- Two-column layouts possible.
- Touch targets ≥44px.
- Mixed touch and pointer interactions.
- Side navigation or compact top navigation.
- Medium section spacing.

**Desktop (1024px+):**

- Multi-column layouts, sidebars, split views.
- Click targets ≥40px (hover augments).
- Full navigation exposed.
- Full section spacing.
- Content maxes out at 1200–1280px, then centers.

---
