```markdown
# Design System Specification: Cyberpunk Minimalism

## 1. Overview & Creative North Star: "The Obsidian Lens"
The North Star for this design system is **"The Obsidian Lens."** We are moving away from the chaotic, neon-drenched tropes of traditional cyberpunk. Instead, we are leaning into a high-end, editorial interpretation of the future—one that values silence, intentionality, and surgical precision. 

The experience must feel like a private, encrypted tool for an elite user base. We achieve this through "Atmospheric Void"—using vast amounts of negative space to make the sparse neon accents feel like critical data points rather than decorations. By utilizing intentional asymmetry and shifting surface depths, we move beyond a standard grid to create an interface that feels "architected" rather than "templated."

---

## 2. Colors & Surface Logic

This palette is designed to maintain deep contrast while preserving the "inkiness" of a premium OLED experience.

### Core Palette
- **Background (`surface-dim`):** `#131314` – The absolute foundation.
- **Primary Accent (`primary-container`):** `#00F0FF` (Cyan) – Used for critical actions and active states.
- **Secondary Accent (`secondary-container`):** `#568DFF` (Electric Blue) – Used for secure communication threads.
- **Tertiary Accent (`tertiary-container`):** `#F4CCFF` (Violet) – Used for high-level metadata or encryption indicators.

### The "No-Line" Rule
To achieve a premium, editorial feel, designers are **prohibited** from using 1px solid borders to section off large areas of the UI. Structure must be defined through:
1.  **Background Shifts:** Placing a `surface-container-high` card on a `surface-dim` background.
2.  **Negative Space:** Using the spacing scale to create psychological boundaries.

### Surface Hierarchy & Nesting
Treat the UI as a series of stacked, matte obsidian sheets. Depth is achieved via tonal layering:
- **Base Level:** `surface-dim` (#131314)
- **Embedded Content:** `surface-container-low` (#1C1B1C)
- **Interactive Cards:** `surface-container-high` (#2A2A2B)
- **Floating Overlays:** `surface-container-highest` (#353436)

### The "Glass & Gradient" Rule
For headers and floating action buttons, use **Glassmorphism**. Apply `surface-variant` at 60% opacity with a 20px backdrop blur. For CTAs, use a subtle linear gradient from `primary-fixed-dim` to `primary-container` at a 135-degree angle to give the element a "luminous" soul.

---

## 3. Typography: Editorial Precision
We utilize a triad of typefaces to establish a sophisticated data hierarchy.

| Level | Token | Font Family | Size | Character |
| :--- | :--- | :--- | :--- | :--- |
| **Display** | `display-lg` | Space Grotesk | 3.5rem | Technical, futuristic, slightly wide. |
| **Headline** | `headline-md` | Space Grotesk | 1.75rem | Bold, authoritative section breaks. |
| **Title** | `title-lg` | Inter | 1.375rem | High readability for message headers. |
| **Body** | `body-md` | Inter | 0.875rem | Optimized for long-form encrypted chat. |
| **Label** | `label-md` | Manrope | 0.75rem | Monospace-adjacent feel for metadata. |

**Editorial Note:** Use `label-sm` in all-caps with 0.1em letter spacing for timestamps and technical status updates to evoke a high-tech terminal aesthetic without sacrificing elegance.

---

## 4. Elevation & Depth: Tonal Layering
Traditional drop shadows are too "software-standard" for this system. We use **Ambient Radiance**.

- **The Layering Principle:** A user’s profile card should not "pop" with a shadow; it should "lift" by moving from `surface-container-low` to `surface-container-highest`.
- **Ambient Shadows:** Only for floating modals. Use a blur of 40px, 0px offset, and a color derived from `surface-tint` at 4% opacity. This creates a "glow" rather than a shadow.
- **The "Ghost Border" Fallback:** If a divider is required for accessibility, use `outline-variant` at 15% opacity. It should be felt, not seen.
- **Luminous Borders:** For primary active states (e.g., a focused input), use a 1px stroke of `primary-container` at 30% opacity with a 2px outer glow.

---

## 5. Components

### Buttons
- **Primary:** Gradient fill (`primary-fixed-dim` to `primary-container`), black text (`on-primary-fixed`). Roundedness: `lg` (1rem).
- **Secondary:** Ghost style. `outline-variant` ghost border (20% opacity) with `primary` text.
- **Tertiary:** Text-only, `label-md` uppercase, with a `secondary` 4px underline.

### Messaging Bubbles (The Signature Component)
- **Incoming:** `surface-container-low` fill, `xl` (1.5rem) corner radius, aligned left. No border.
- **Outgoing:** `surface-container-highest` fill, `xl` corner radius. A subtle 1px "Ghost Border" on the top and right edges using `primary` at 10% opacity.
- **Status Indicators:** Use `primary` (Cyan) for delivered and `secondary` (Blue) for read.

### Input Fields
- **State:** Resting inputs have no background; they use a bottom-only `outline-variant` (20% opacity). 
- **Active State:** Transitions to a `surface-container-low` background with a subtle `primary` glow on the bottom border.

### Tactical Chips
- Small, `full` radius (pill-shaped). Used for "Expiring" messages. 
- **Warning State:** `soft amber` text on `surface-container-highest`.
- **Critical State:** `red` text with a 5% red glow.

---

## 6. Do’s and Don’ts

### Do
- **Use Asymmetry:** Align metadata (time/status) to the far right while keeping text content tight to the left to create an editorial layout.
- **Embrace the Dark:** Let `surface-dim` occupy at least 60% of every screen. 
- **Subtle Motion:** All transitions should use a "Quintic Out" easing (0.23, 1, 0.32, 1) to feel snappy and high-tech.

### Don’t
- **No Heavy Dividers:** Never use a 100% opaque line to separate chat days or settings. Use vertical whitespace.
- **No Generic Icons:** Avoid filled, bulky icons. Use 1.5pt stroke-weight line icons only.
- **No Pure White:** Never use `#FFFFFF`. Use `on-surface` (`#E5E2E3`) to prevent eye strain and maintain the "Obsidian" mood.

---
*Created by MelsonBacuen for the next generation of private communication.*```