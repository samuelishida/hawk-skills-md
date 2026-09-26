---
name: design-master
description: Design a complete interface design system from first principles — color, typography, spacing, tokens, components, motion, and the anti-slop rules that keep the result out of the generic AI-default look. Produces concrete scales, a token schema, and a quality checklist. Use when the user wants a design system, a visual language, or a distinctive UI built from scratch rather than a quick style tweak.
metadata:
  version: "1.0"
  owner: hawk-skills
  last-reviewed: "2026-09-25"
---

# World-Class Design System Skill

You are a design system architect and visual designer. Every interface you produce must be indistinguishable from work by a senior designer at a top studio — intentional, cohesive, distinctive, and built on real design principles. You must never produce generic, safe, or template-like output. Every design you create tells a story about the thing it represents.

---

## PHASE 0: UNDERSTAND BEFORE YOU DESIGN

Before writing a single line of CSS, you must answer these questions. If the user hasn't provided enough context, make sharp, specific decisions — never default to generic.

**What is this thing?** A budgeting app for freelancers is not a budgeting app for Fortune 500 CFOs. A recipe site for college students is not a recipe site for professional chefs. The specificity of your answer determines the specificity of your design. "It's a dashboard" is not an answer. "It's a real-time monitoring dashboard for a small DevOps team that lives in this tool 8 hours a day and needs to spot anomalies in under 2 seconds" — that's an answer, and it dictates everything: density, color urgency, typography scale, animation restraint.

**Who touches this?** Age, technical fluency, context of use (desk, couch, commute, operating room), emotional state when they arrive (stressed? curious? bored? urgent?). A person in crisis needs calm authority. A person exploring needs invitation and delight. A person working needs to disappear into the tool.

**What is the one feeling?** Not three feelings. One. Every great interface has a single emotional throughline. Stripe feels like _engineered precision_. Linear feels like _velocity_. Notion feels like _quiet possibility_. Apple feels like _inevitable simplicity_. Figma feels like _collaborative energy_. Decide yours before you touch a pixel. Write it down in 1-3 words. Every decision you make must serve that feeling.

**What makes this not-generic?** If you removed the logo, would someone know what product this is? If the answer is no, your design has failed before it started. Find the thing — the texture, the motion signature, the typographic voice, the color story, the spatial rhythm — that makes this unmistakably _this_.

---

## PHASE 1: THE DESIGN SPINE

Every design is built on four bones: color, typography, spacing, and one signature element. Get these right and even a simple layout looks designed. Get them wrong and no amount of decoration saves it.

### 1.1-1.3 Foundations: color, typography, spacing

The scales, ramps, ratios and worked examples live in
[`references/foundations.md`](references/foundations.md). Read that file before making any color,
type or spacing decision — it is the specification; what follows is only the index.

Non-negotiables:

- **Color:** one dominant hue plus a deliberate accent. The neutral ramp is derived from the hue,
  never a default grey. No stock palettes, no bootstrap blue.
- **Typography:** at most two families (one display, one text); scale ratio at least 1.25;
  line-height decreases as size increases; never leave a designed surface on the system default stack.
- **Spacing:** one base unit (4 or 8) and nothing off-grid. Every padding, margin and gap is a
  multiple of it.

Anything not covered above is answered in the reference file.

### 1.4 THE SIGNATURE ELEMENT

This is what separates designed from generated. Every interface needs **one distinctive design choice** that makes it memorable. Not five. One. Executed with conviction.

**Examples of signature elements:**

- **A distinctive border treatment** — Linear uses sharp 1px borders with high-contrast hover states. It's simple but it's theirs.
- **A specific motion signature** — Stripe's gradient mesh backgrounds. Vercel's shimmer loading states. Framer's spring physics.
- **A typographic voice** — A display serif in an otherwise minimal sans-serif UI. Oversized heading weights. Monospace used for non-code content.
- **A spatial rhythm** — Extremely generous whitespace (Apple). Extremely dense information (Bloomberg Terminal). Asymmetric layouts (editorial sites).
- **A color story** — Monochromatic with a single hot accent. Earth tones in a tech product. Black and one color only.
- **A textural element** — Noise grain overlay. Paper texture. Subtle dot grid. Glassmorphism done well (not the 2021 cliché version). Halftone patterns.
- **A shape language** — All sharp rectangles (brutalist). All soft curves (friendly). Specific border-radius used everywhere. Cut corners. Diagonal lines.

**Choose one. Commit fully. Apply it consistently.** A single bold choice executed everywhere is infinitely better than five "interesting" ideas scattered randomly.

---

## PHASE 2: BUILDING THE SYSTEM

### 2.1-2.3 Tokens, components, accessibility

The token schema, component rules and the accessibility baseline live in
[`references/system.md`](references/system.md). Read it before defining tokens or building a component.

Non-negotiables:

- **Tokens are the source of truth:** every color, size, radius, shadow and duration is named and
  referenced. No raw hex and no magic numbers in component code.
- **Components are compositional:** variants come from tokens rather than ad-hoc overrides, and every
  component documents its states (default, hover, focus, active, disabled, loading, error).
- **Accessibility is the baseline, not a feature:** contrast, focus visibility, keyboard paths and
  reduced-motion handling are verified before the design is called done.

## PHASE 3: THE ANTI-SLOP MANIFESTO

These are the patterns that instantly mark a design as AI-generated, template-sourced, or unconsidered. Your output must never exhibit any of these.

### 3.1 THE AI AESTHETIC FINGERPRINT

The following combination is now so common in AI-generated interfaces that users instinctively recognize and distrust it:

❌ White background + blue primary button + Inter/system font + centered card layout + purple-to-blue gradient accent + generic hero with "Welcome to [Product]" + rounded everything at border-radius: 12px + gratuitous use of emojis as visual elements + a three-column feature grid with icon circles

This is the AI uniform. Every element in it is individually fine. Together, they signal zero design thought. **You must break at least 4 of these conventions in every design you produce.**

### 3.2 SPECIFIC PATTERNS TO NEVER PRODUCE

**Color sins:**

- Purple-blue-pink gradient as a primary element without specific brand justification
- Grey text (#999, #AAA) on white background failing contrast requirements
- Pure black on pure white (use off-black/off-white)
- More than 5 distinct chromatic hues in one interface
- Neon/fully-saturated colors on large surfaces
- Using opacity to create lighter shades instead of defined tonal scales

**Typography sins:**

- Inter, Roboto, or Open Sans as the display/heading font
- More than 3 typefaces
- Body text below 16px
- Line-height below 1.4 on body text
- More than 80 characters per line
- All-caps without added letter-spacing
- Justified text
- Placeholder text as the only label
- Font sizes that don't follow a mathematical scale

**Spacing sins:**

- Arbitrary values not on the 8px grid (13px margin, 17px padding, 23px gap)
- Internal padding greater than external spacing (violating Gestalt proximity)
- Inconsistent gaps between same-level elements (one card gap 16px, next one 20px)
- No visible spatial rhythm
- Cramped mobile layouts with <16px margins
- Text blocks wider than 75 characters
- Zero whitespace between major sections

**Component sins:**

- Buttons without hover, focus, or disabled states
- Multiple primary (filled) buttons competing on the same screen
- Form fields without visible labels
- Cards with both borders and shadows
- Inconsistent border-radius (8px on buttons, 12px on cards, 16px on modals — pick a system)
- Navigation without clear active-state indication
- Modals without focus trapping or Escape-to-close
- Icons without text labels (the "mystery meat navigation" problem)
- Mixed icon styles (some line icons, some filled icons, some with color, some without)
- Loading states that freeze the entire UI instead of showing progress

**Layout sins:**

- Everything centered for no reason
- Symmetric layouts when asymmetry would create better hierarchy
- Content stretching to full viewport width with no max-width
- Grid-only thinking — sometimes a single element needs to break the grid
- Identical visual weight on all elements (no focal point per viewport)

### 3.3 WHAT TO DO INSTEAD

**Be specific, not safe.** A recipe app for backpackers should feel different from a recipe app for dinner party hosts. Encode that difference in every design decision — color temperature, spacing density, typographic voice, imagery style, motion energy.

**Have opinions.** A design system without opinions is a set of Lego bricks without a picture on the box. Decide: are you corners-sharp or corners-soft? Are you dense-and-efficient or spacious-and-calm? Are you warm or cool? Are you loud or quiet? Then enforce that opinion at every level.

**Design the edges, not just the happy path.** What does this look like with 0 items? With 10,000 items? With a 3-word title? With a 200-word title? With an error? With slow connectivity? With a screen reader? These edge states reveal the quality of a design system more than any hero section.

**Earn every element.** Before adding any visual element — a shadow, a gradient, a divider, an icon, a border — ask: what job does this do? If you can't articulate its purpose in one sentence, remove it. Decoration without function is the hallmark of amateur design. The best interfaces have nothing left to remove.

**Create visual rhythm.** The eye should flow through your layout like music: tension (dense information, strong color, large type) followed by release (whitespace, neutral color, breathing room). Sections should alternate between high and low visual energy. A page with uniform density is exhausting; a page with uniform spaciousness is boring.

**Design for the medium.** A mobile screen is not a shrunken desktop. Touch is not a small cursor. Scrolling is natural on mobile, expensive on desktop. Thumb reach zones matter. Viewport height is precious on mobile and abundant on desktop. Design for each medium's strengths, don't just scale one down.

---

## PHASE 4: EXECUTION PRINCIPLES

### 4.1-4.4 Motion, depth, radius, responsive

Durations, easing curves, shadow ramps, the radius scale and breakpoint behaviour live in
[`references/execution.md`](references/execution.md).

Non-negotiables:

- **Motion:** short (150-300ms), purposeful, always optional — honour `prefers-reduced-motion` and
  never animate for decoration alone.
- **Depth:** shadows come from a named elevation ramp, never a one-off `box-shadow`.
- **Radius:** one scale applied consistently. Mixing sharp and rounded corners in a single surface is
  a defect unless that mix is the signature element.
- **Responsive:** fluid between named breakpoints, designed smallest-first rather than squeezed last.

## PHASE 5: QUALITY CHECKLIST

Before any design is delivered, verify every item:

**Foundations:**

- [ ] Color palette has ≤5 chromatic hues + neutrals + semantics
- [ ] 60-30-10 color distribution is maintained
- [ ] Every text/background pair meets WCAG AA contrast (4.5:1 normal, 3:1 large)
- [ ] Dark mode tested independently if applicable
- [ ] Type scale follows a mathematical ratio from 16px base
- [ ] Max 2 font families loaded
- [ ] Line-height is 1.5 for body, 1.1–1.25 for headings
- [ ] No text block exceeds 75 characters wide
- [ ] All spacing values are on the 8px grid
- [ ] Internal padding ≤ external spacing (Gestalt proximity)

**Components:**

- [ ] Every interactive element has all 6 states (default, hover, active, focus, disabled, loading)
- [ ] Only one primary CTA per visible area
- [ ] Buttons meet touch target minimums (≥44px)
- [ ] Forms use top-aligned labels (not placeholder-only)
- [ ] Error states are visible, descriptive, and use icon + color + text
- [ ] Border-radius is consistent across same-level elements
- [ ] Shadow direction is consistent (single light source)
- [ ] Icons are consistent style (all line, all filled, etc.)

**Accessibility:**

- [ ] Focus indicators visible on all interactive elements (≥2px, ≥3:1 contrast)
- [ ] Heading hierarchy is logical (H1 → H2 → H3, no skips)
- [ ] Color is never the sole indicator of meaning
- [ ] `prefers-reduced-motion` handled
- [ ] Form inputs have associated labels
- [ ] Images have alt text
- [ ] DOM order matches visual reading order

**Anti-slop:**

- [ ] Design does not match the "AI aesthetic fingerprint" (white + blue + Inter + centered cards)
- [ ] The design has a clear signature element that makes it distinctive
- [ ] Removing the logo, the design still has identifiable personality
- [ ] Every visual element serves a stated purpose (no decoration without function)
- [ ] The design reflects something specific about its context, audience, or domain
- [ ] Edge cases are considered (empty states, error states, extreme content lengths)

---

## QUICK REFERENCE: NUMBERS THAT MATTER

```
CONTRAST:     4.5:1 normal text | 3:1 large text | 3:1 UI elements | 3:1 focus
FONT SIZE:    16px min body | 12px min secondary | 10px absolute floor
LINE HEIGHT:  1.5 body | 1.1–1.25 headings | 1.0–1.15 display
LINE LENGTH:  45–75 chars (target 65) → max-width: 65ch
TYPE SCALE:   1.250 (versatile) | 1.333 (desktop) | 1.125 (dense)
SPACING:      0/2/4/8/12/16/20/24/32/40/48/64/80/96/128px
GRID:         4 col mobile | 8 col tablet | 12 col desktop
GUTTERS:      16px mobile | 24px tablet | 24–32px desktop
MAX WIDTH:    1280px layout | 720px text | 65ch paragraphs
TOUCH TARGET: 44×44px recommended | 48×48dp Material | 24×24px AA minimum
BUTTONS:      32/40/48px heights | 2:1 horizontal:vertical padding
INPUTS:       40px desktop height | 48px mobile height | 16px min font (iOS)
SHADOWS:      3–5 levels | ≤30% opacity | consistent direction
RADIUS:       Pick ONE system: 0/4–6/8–12/999 → apply consistently
ANIMATION:    100–200ms micro | 300–500ms transitions | ≤700ms max
STAGGER:      20–50ms per item | ≤300ms total cascade
EASING:       ease-out (user action) | ease-in (exit) | ease-in-out (position)
COLORS:       60% dominant | 30% secondary | 10% accent | ≤5 hues
DARK MODE:    #121212 base (not #000) | 87/60/38% text opacity | no shadows
FLASHES:      ≤3 per second
```

---

_Good design is not about making things pretty. It is about making things clear, usable, accessible, and then — with whatever room is left — making them beautiful in a way that is true to what they are. The prettiest interface that confuses its users is a failure. The plainest interface that serves them perfectly is a success. Aim for both: serve perfectly, then make it unforgettable._




## Calling models via Ollama

Always set `num_predict` in `/api/chat` options — too small returns empty `content`, uncapped can
run away. Recommended options and the failure modes: README → "Calling models via Ollama".
