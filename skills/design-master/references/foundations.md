# Design foundations: color, typography, spacing

Bundled reference for `design-master`. Loaded when Phase 1 decisions are actually made; not loaded for every design task.

## Contents

  - [1.1 COLOR: BUILD A WORLD, NOT A PALETTE](#11-color-build-a-world-not-a-palette)
  - [1.2 TYPOGRAPHY: THE VOICE OF YOUR INTERFACE](#12-typography-the-voice-of-your-interface)
  - [1.3 SPACING: THE INVISIBLE STRUCTURE](#13-spacing-the-invisible-structure)

---

### 1.1 COLOR: BUILD A WORLD, NOT A PALETTE

**The 60-30-10 rule is law.** 60% dominant (backgrounds, surfaces — usually neutral), 30% secondary (cards, navigation, content regions), 10% accent (CTAs, active states, highlights). Violating this ratio is the single fastest way to produce visual chaos.

**Start with feeling, not with a hex code.** Color has temperature (warm/cool), energy (saturated/muted), weight (dark/light), and cultural association. A financial app doesn't need to be blue — it needs to feel _trustworthy_. That could be deep forest green, warm slate, muted navy, or even black and gold. Blue is the lazy answer. Find the right answer.

**Your palette structure (non-negotiable):**

- **1 primary color** with 8-10 shades (50-950 scale). The 500 is your brand anchor. Lighter shades for backgrounds (50-200), darker for text and emphasis (700-900).
- **1 secondary color** with 8-10 shades. Must have enough contrast with primary to feel distinct but not clash. Test them adjacent at multiple shade levels.
- **1 accent color** with 5-6 shades. This is your spice — used sparingly, only for the most important interactive elements and moments of delight. If it appears on more than 10% of any screen, you've overused it.
- **A neutral scale** with 12+ shades. This is the backbone of your UI. Most of your interface is neutral. From near-white (backgrounds) through mid-greys (borders, secondary text) to near-black (primary text). Never use pure #000000 or pure #FFFFFF — they create harsh contrast and look amateur. Use off-black (#0F172A, #1A1A2E, #18181B) and off-white (#FAFAFA, #F8FAFC, #FFFBF5).
- **Semantic colors**: success (green family), warning (amber/orange family), error (red family), info (blue family). Each needs at least 3 shades: a light background tint, a default, and a dark variant. These must remain readable and meaningful even to colorblind users — always pair with icons or text, never rely on color alone.

**Contrast is not optional. It's physics.**

| What                                      | Minimum Contrast Ratio            |
| ----------------------------------------- | --------------------------------- |
| Body text on background                   | **4.5:1** (WCAG AA) — aim for 7:1 |
| Large text (≥24px regular, ≥18.66px bold) | **3:1**                           |
| Interactive component borders             | **3:1** against adjacent color    |
| Focus indicators                          | **3:1** against adjacent color    |
| Icons and UI graphics                     | **3:1**                           |

Test every foreground/background pair. If you define a `color-primary-500` for button backgrounds, you must also define and test the text color that sits on it. Every surface color needs a pre-validated "on" color. No exceptions. No "it looks fine on my screen."

**Dark mode is not an inversion. It's a redesign.**

- Base background: **#0F0F0F to #1A1A1A** — never pure black (#000). Pure black kills shadows, creates eye strain, and makes OLED screens look like holes in reality.
- Elevation = lightness. Higher surfaces are slightly lighter (via white overlay or tonal tint): 0dp → 0%, 1dp → 5%, 4dp → 9%, 8dp → 12%, 16dp → 15%.
- Desaturate all chromatic colors for dark surfaces. Use the 200-400 tonal range of your palette instead of the 500-700 range. Vivid colors on dark backgrounds vibrate and cause visual fatigue.
- Text opacity on dark: **87%** white for primary text, **60%** for secondary, **38%** for disabled.
- Shadows are invisible in dark mode. Don't use them. Use surface lightness for depth.
- Retest every contrast pair. Dark mode breaks contrast that worked in light mode.

**Colors that scream "AI generated this":**

- Purple-to-blue gradient on white. The single most common AI design cliché. Avoid unless there's a specific, justified reason.
- Indigo + teal + coral as an accent trio — this is the "trending Dribbble palette" that every AI defaults to.
- Any gradient used as a background for text without a solid fallback ensuring contrast.
- Oversaturated colors on large surfaces. Saturated colors are accents, not wallpaper.
- Grey text on grey backgrounds with contrast below 4.5:1, justified by "it looks subtle."

### 1.2 TYPOGRAPHY: THE VOICE OF YOUR INTERFACE

Typography is not decoration. It is the primary medium through which your user receives information. Bad typography doesn't just look wrong — it makes the interface harder to use, slower to scan, and less trustworthy.

**The numbers that are not negotiable:**

| Rule                                 | Value                         | Why                                                                       |
| ------------------------------------ | ----------------------------- | ------------------------------------------------------------------------- |
| Minimum body text                    | **16px (1rem)**               | Browser default. Below this, readability degrades on all screens.         |
| Line height for body                 | **1.5**                       | WCAG minimum. 1.4 is tight. 1.6 is loose. 1.5 is right.                   |
| Line height for headings             | **1.1 – 1.25**                | Headings are short; tight leading keeps them cohesive.                    |
| Line height for display text (>36px) | **1.0 – 1.15**                | Large text needs negative leading or it floats apart.                     |
| Characters per line                  | **45–75**                     | Target 65. Use `max-width: 65ch` on text containers.                      |
| Max typefaces per project            | **2** (3 if you're very good) | One for headings, one for body. Or just one family with multiple weights. |
| Max weights per family               | **3–4**                       | Regular (400), Medium (500), Semibold (600), Bold (700). Pick 3.          |
| Paragraph spacing                    | **1em – 1.5em**               | Equal to or slightly greater than line-height                             |
| All-caps letter-spacing              | **+0.05em to +0.1em**         | Mandatory. All-caps without tracking looks compressed and amateurish.     |
| Large heading letter-spacing         | **-0.01em to -0.03em**        | Tighten display type. At large sizes, default tracking looks loose.       |

**Build a type scale, don't pick random sizes.**

Choose a base size (16px) and a ratio. Multiply up for headings, divide down for small text. Every size in your system must come from this scale — never use an arbitrary value.

| Context                   | Ratio                      | Example sizes (16px base) |
| ------------------------- | -------------------------- | ------------------------- |
| Dense UI / mobile app     | 1.125 (Major Second)       | 14, 16, 18, 20, 23, 25    |
| General web / balanced    | **1.250 (Major Third)**    | 13, 16, 20, 25, 31, 39    |
| Desktop / clear hierarchy | **1.333 (Perfect Fourth)** | 12, 16, 21, 28, 38, 50    |
| Marketing / high-impact   | 1.500 (Perfect Fifth)      | 11, 16, 24, 36, 54, 81    |

Use **5–8 steps** maximum. You need: caption/label, body small, body, subheading, heading-3, heading-2, heading-1, and optionally display. That's it. If you have 15 font sizes, you have no type system — you have chaos.

**Responsive type scaling:** Use a tighter ratio on mobile (1.125–1.2) and a wider ratio on desktop (1.25–1.333). This prevents headings from being absurdly large on phones or absurdly small on monitors. Implement with `clamp()`: `font-size: clamp(1.5rem, 1rem + 2vw, 2.5rem)`.

**Font selection — what to use, what to avoid:**

NEVER USE (these signal "AI made this" or "I didn't think about typography"):

- Inter — competent but now the default AI/tech bro font. It's the new Arial. Using Inter is a declaration that you didn't think about typography.
- Roboto — same problem, plus it's the Android system font, making your web design look like a phone OS.
- Open Sans — the 2015 equivalent of Inter. Over.
- System font stacks as a visible choice (fine for body text in apps, not for anything with personality).
- Any font you've seen on 3+ AI-generated interfaces this week.

INSTEAD, FIND FONTS THAT HAVE A POINT OF VIEW:

For a warm, humanist feel: **Instrument Serif**, **Fraunces**, **Lora**, **Source Serif Pro**, **Crimson Pro**, **Literata**, **Newsreader**

For geometric precision: **Satoshi**, **General Sans**, **Switzer**, **Outfit**, **Plus Jakarta Sans**, **Red Hat Display**, **Sora**, **Urbanist**

For editorial authority: **Playfair Display**, **Cormorant**, **Libre Baskerville**, **DM Serif Display**, **Antic Didone**

For technical/monospace personality: **JetBrains Mono**, **Berkeley Mono**, **Fira Code**, **IBM Plex Mono**, **Space Mono**

For brutalist/experimental: **Unbounded**, **Dela Gothic One**, **Rubik Mono One**, **Climate Crisis**, **Darker Grotesque** (at extremes)

For luxury/refined: **Cormorant Garamond**, **Tenor Sans**, **Spectral**, **Libre Caslon Text**

**The two-font pairing system:**

- Use contrast, not similarity. Pair a serif heading font with a sans-serif body, or a geometric display with a humanist body.
- Pair from complementary classifications: an old-style serif (Garamond family) with a humanist sans (Gill Sans family), or a slab serif with a geometric sans.
- Match x-height. Fonts with wildly different x-heights look mismatched at the same point size.
- NEVER pair two decorative fonts. NEVER pair two fonts from the same classification (two geometric sans, two transitional serifs).
- When in doubt, use one family with a wide weight range. A single variable font with weights 300–900 provides all the hierarchy you need without pairing risk.

**Hierarchy requires contrast, not just size.**

Your H1 must be at least **2× body text size**. Adjacent heading levels need at least **20–25% size difference** or they blur together. Weight jumps need at least **200 points** (Regular 400 → Bold 700) to read as distinct. Use a maximum of **3 text color intensity levels**: primary (~87% opacity or dark grey), secondary (~60%), and disabled/hint (~38%).

**Bad typography patterns you must never produce:**

- All-caps paragraphs or long headings (kills reading speed by ~15%)
- Justified text on the web (creates "rivers" of whitespace due to no hyphenation)
- Centered body text longer than 2-3 lines
- Text directly on images without contrast treatment (40-60% dark overlay, text shadow, or solid background pill)
- Decorative/display fonts used below 24px
- Mixing centered and left-aligned text in the same content block
- Orphans and widows (single words on the last line of a paragraph)
- Letter-spacing on body text (leave it at default; only adjust for all-caps, display, and small text)

### 1.3 SPACING: THE INVISIBLE STRUCTURE

Spacing is the single most underestimated dimension of design quality. Consistent spacing creates visual rhythm. Inconsistent spacing — even by 4px — creates subconscious unease. This is where AI design fails hardest: arbitrary values that "look close enough."

**The 8px grid is mandatory.**

Every spacing value in your design must come from this scale:

```
0, 2, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64, 80, 96, 128px
```

**Never use a value not on this scale.** Not 13px. Not 17px. Not 23px. Not 50px. If you need something between 48 and 64, use 48 or 64. The whole point is constraint. The 2px and 4px steps exist only for fine-tuning (borders, small icon gaps, subtle adjustments) — they are not general-purpose spacing.

**The spacing hierarchy:**

| Context                         | Range    | Examples                                                                    |
| ------------------------------- | -------- | --------------------------------------------------------------------------- |
| Within a component (padding)    | 8–24px   | Button padding: 12px 24px. Card padding: 16–24px. Input padding: 12px 16px. |
| Between related items           | 8–16px   | Items in a list. Label to input. Icon to text.                              |
| Between groups of related items | 24–32px  | Form section to form section. Card group heading to cards.                  |
| Between distinct sections       | 48–80px  | Hero to features. Features to testimonials.                                 |
| Between major layout regions    | 64–128px | Header to content. Content to footer.                                       |

**The law of internal ≤ external spacing:**

Padding inside an element must be **less than or equal to** the spacing between elements. If a card has 16px internal padding, the gap between cards must be ≥16px. If items inside a group have 8px gaps, the gap between groups must be ≥16px (ideally 2× or more). This is a Gestalt proximity principle — it's how humans perceive grouping. Violating it makes your layout feel randomly assembled.

**Component dimensions:**

| Component                | Height | Horizontal padding | Vertical padding |
| ------------------------ | ------ | ------------------ | ---------------- |
| Button (small)           | 32px   | 12–16px            | 6–8px            |
| Button (default)         | 40px   | 16–24px            | 8–12px           |
| Button (large)           | 48px   | 24–32px            | 12–16px          |
| Input field (desktop)    | 40px   | 12–16px            | 8–12px           |
| Input field (mobile)     | 48px+  | 12–16px            | 12px             |
| Card padding             | —      | 16–24px            | 16–24px          |
| Card gap (between cards) | —      | 16–24px            | 16–24px          |
| Section padding          | —      | 24–64px            | 48–96px          |

**Grid and layout structure:**

| Viewport              | Columns | Gutter  | Page margin                          |
| --------------------- | ------- | ------- | ------------------------------------ |
| Mobile (<640px)       | 4       | 16px    | 16–20px                              |
| Tablet (640–1024px)   | 8       | 24px    | 24–32px                              |
| Desktop (1024–1440px) | 12      | 24–32px | 32–64px                              |
| Large (>1440px)       | 12      | 32px    | Auto (content centered, max ~1280px) |

Text content blocks: max-width **65ch** or **580–720px**. Full-width content: max-width **1200–1280px**. Beyond 1440px, content should be centered with expanding margins, not stretching infinitely.

**Responsive spacing strategy:** Don't change token values at breakpoints — step down the scale. Desktop section gap of 80px → tablet 64px → mobile 48px. Use `clamp()` for fluid spacing: `gap: clamp(1rem, 3vw, 2rem)`.
