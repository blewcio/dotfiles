# UX/UI Design: [Project Name]

## Design Overview

**Design Philosophy**: [1-2 sentences on design approach]
**Primary Users**: [From concept.md]
**Key Design Goals**: [Usability, accessibility, aesthetics priorities]

---

## User Flows

### [Flow Name, e.g., "Task Creation Flow"]

**User Goal**: [What user wants to accomplish]

**Steps**:
1. [Starting point] → [Action] → [Screen/State]
2. [Next action] → [Result]
3. [Completion state]

**Screens Involved**:
- Screen 1: [Name and purpose]
- Screen 2: [Name and purpose]

**Error Paths**:
- If [condition]: [What happens, how to recover]

[Repeat for each major user flow]

---

## Wireframes

### [Screen Name]

**Purpose**: [What this screen does]
**User Story**: [Reference from concept.md]

**Layout** (describe or ASCII art):
```
┌─────────────────────────────────────┐
│  Header                             │
│  [Logo]  [Nav]          [Profile]   │
├─────────────────────────────────────┤
│                                     │
│  Main Content Area                  │
│  ┌───────────────────────────────┐  │
│  │ [Component]                   │  │
│  │ [Component]                   │  │
│  └───────────────────────────────┘  │
│                                     │
│  [Action Buttons]                   │
├─────────────────────────────────────┤
│  Footer                             │
└─────────────────────────────────────┘
```

**Components**:
- [Component 1]: [Description, behavior]
- [Component 2]: [Description, behavior]

**Interactions**:
- [Element]: [What happens on click/hover/etc.]

**Responsive Behavior**:
- Mobile: [How layout adapts]
- Tablet: [How layout adapts]
- Desktop: [Full layout as above]

[Repeat for each key screen]

---

## Design System

### Color Palette

**Primary Colors**:
- Primary: `#[HEX]` - [Usage, e.g., "Buttons, links, key actions"]
- Primary Dark: `#[HEX]` - [Usage]
- Primary Light: `#[HEX]` - [Usage]

**Secondary Colors**:
- Secondary: `#[HEX]` - [Usage]

**Semantic Colors**:
- Success: `#[HEX]` - [Green for positive actions]
- Warning: `#[HEX]` - [Orange for caution]
- Error: `#[HEX]` - [Red for errors]
- Info: `#[HEX]` - [Blue for information]

**Neutral Colors**:
- Background: `#[HEX]`
- Surface: `#[HEX]`
- Text Primary: `#[HEX]`
- Text Secondary: `#[HEX]`
- Border: `#[HEX]`

**Accessibility Notes**:
- All text colors meet WCAG AA contrast ratios (4.5:1 minimum)
- Error red is distinguishable by pattern, not color alone

### Typography

**Font Family**: [Font name, fallback stack]

**Type Scale**:
- H1: [Size]px / [Line height] / [Weight] - [Usage]
- H2: [Size]px / [Line height] / [Weight] - [Usage]
- H3: [Size]px / [Line height] / [Weight] - [Usage]
- Body: [Size]px / [Line height] / [Weight] - [Usage]
- Small: [Size]px / [Line height] / [Weight] - [Usage]
- Caption: [Size]px / [Line height] / [Weight] - [Usage]

**Accessibility Notes**:
- Minimum font size: 14px (for AA compliance)
- Line height: 1.5 minimum for readability

### Spacing System

**Base Unit**: 8px (or 4px for tighter grids)

**Scale**:
- xs: 4px
- sm: 8px
- md: 16px
- lg: 24px
- xl: 32px
- 2xl: 48px

**Grid**: [e.g., "12-column grid with 24px gutters"]

### Component Library

#### Button

**Variants**:
- Primary: [Description of style]
- Secondary: [Description of style]
- Tertiary/Ghost: [Description of style]
- Destructive: [Description of style]

**States**:
- Default: [Colors, border, shadow]
- Hover: [Changes on hover]
- Active/Pressed: [Changes on click]
- Disabled: [Grayed out, not interactive]
- Loading: [Spinner, disabled state]

**Sizes**: Small, Medium, Large
**Accessibility**: Focus ring, keyboard navigable, ARIA labels

#### Input Field

**States**: Default, Focus, Filled, Error, Disabled
**Validation**: Inline error messages, success indicators
**Accessibility**: Labels, error announcements, required indicators

[Repeat for each component: Cards, Modals, Dropdowns, etc.]

### Icons

**Style**: [Outline, Filled, Duotone, etc.]
**Size**: [16px, 24px, 32px standard sizes]
**Library**: [e.g., "Heroicons, Material Icons, custom"]
**Accessibility**: Always paired with text labels or aria-label

### Interaction Patterns

**Navigation**:
- [Pattern used, e.g., "Top navigation with hamburger menu on mobile"]

**Loading States**:
- [Skeleton screens, spinners, progress bars]

**Empty States**:
- [Illustrations, helpful messaging, call-to-action]

**Error Handling**:
- [Inline validation, toast notifications, error pages]

**Feedback**:
- [Success toasts, confirmation modals, undo actions]

---

## Responsive Design Strategy

**Breakpoints**:
- Mobile: < 640px
- Tablet: 640px - 1024px
- Desktop: > 1024px

**Approach**: [Mobile-first, Desktop-first, etc.]

**Key Adaptations**:
- [How navigation changes across breakpoints]
- [How layout reflows on smaller screens]
- [Touch vs mouse interaction considerations]

---

## Accessibility Compliance

**Target Level**: WCAG 2.1 AA

**Key Considerations**:
- ✅ Color contrast ratios meet 4.5:1 minimum
- ✅ All interactive elements keyboard accessible
- ✅ Focus indicators clearly visible
- ✅ Form errors announced to screen readers
- ✅ Semantic HTML used throughout
- ✅ Alt text for all images
- ✅ Skip navigation links provided
- ✅ Responsive zoom up to 200% without horizontal scroll

**Testing Recommendations**:
- [Tools to use: axe DevTools, WAVE, keyboard testing]

---

## Design Rationale

**Why These Choices**:
[2-4 sentences explaining key design decisions, e.g.:]
- Simple, flat design reduces cognitive load for [user type]
- High contrast mode supports [accessibility requirement]
- Card-based layout supports [specific user workflow]
- Minimal form fields reduces friction for [user goal]

**Usability Principles Applied**:
- [Nielsen's heuristics, Material Design principles, etc.]

**Platform Considerations**:
- [Why certain patterns chosen for web vs mobile vs desktop]

---

**Status**: ✅ Approved by Bob on [date]
**Next Phase**: Architecture Design
**Author**: ux-ui-designer agent
