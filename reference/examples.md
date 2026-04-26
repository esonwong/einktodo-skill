# Layout examples

Five worked patterns for an 800×480 BW screen. Adjust dimensions to your device.

---

## 1. Flow document (simplest)

Top-down stack. Each child is `width: "fill"` by default.

```json
{
  "device_id": "ckxxx",
  "root": {
    "type": "box",
    "layout": "flow",
    "style": { "padding": 24, "gap": 12 },
    "children": [
      { "type": "text", "text": "Standup",
        "style": { "font_size": 36, "font_weight": "bold" } },
      { "type": "divider" },
      { "type": "list", "items": [
        { "text": "Yesterday: shipped agent display", "checked": true },
        { "text": "Today: write skill examples" },
        { "text": "Blocker: none" }
      ], "style": { "font_size": 24 } }
    ]
  }
}
```

---

## 2. Two-column comparison

`row` container with two `column` children that share the gap.

```json
{
  "device_id": "ckxxx",
  "root": {
    "type": "box",
    "layout": "row",
    "style": { "padding": 20, "gap": 24 },
    "children": [
      {
        "type": "box", "layout": "column", "width": "fill",
        "style": { "gap": 8, "background": "white",
                   "border": { "width": 2, "color": "black", "radius": 8 },
                   "padding": 16 },
        "children": [
          { "type": "text", "text": "PROS",
            "style": { "font_size": 28, "font_weight": "bold", "align": "center" } },
          { "type": "text", "text": "Free layout · agent-friendly · simple curl",
            "style": { "font_size": 20 } }
        ]
      },
      {
        "type": "box", "layout": "column", "width": "fill",
        "style": { "gap": 8, "background": "white",
                   "border": { "width": 2, "color": "black", "radius": 8 },
                   "padding": 16 },
        "children": [
          { "type": "text", "text": "CONS",
            "style": { "font_size": 28, "font_weight": "bold", "align": "center" } },
          { "type": "text", "text": "Polls every ~1 min · BW only on this device",
            "style": { "font_size": 20 } }
        ]
      }
    ]
  }
}
```

---

## 3. Left-image right-text card

Image on the left, content on the right. Use `row` so children sit
side-by-side; image gets fixed width.

```json
{
  "device_id": "ckxxx",
  "root": {
    "type": "box",
    "layout": "row",
    "style": { "padding": 20, "gap": 16 },
    "children": [
      { "type": "image", "image_id": "abc123",
        "width": 280, "height": 440, "fit": "cover" },
      {
        "type": "box", "layout": "column", "width": "fill",
        "style": { "gap": 8 },
        "children": [
          { "type": "text", "text": "Recipe of the day",
            "style": { "font_size": 32, "font_weight": "bold" } },
          { "type": "text", "text": "Carbonara — pancetta, eggs, pecorino, black pepper.",
            "style": { "font_size": 20 } },
          { "type": "divider" },
          { "type": "list", "items": [
            { "text": "Render guanciale" },
            { "text": "Whisk yolks + pecorino" },
            { "text": "Combine off heat" }
          ], "style": { "font_size": 18 } }
        ]
      }
    ]
  }
}
```

---

## 4. Absolute-positioned alert badge

Use a `box` with `layout: "absolute"` to mix a normal-flow document with a
floating corner badge. Each child specifies its own `x`/`y`.

```json
{
  "device_id": "ckxxx",
  "root": {
    "type": "box",
    "layout": "absolute",
    "children": [
      {
        "type": "box", "x": 24, "y": 24, "width": 752, "height": 432,
        "layout": "flow", "style": { "gap": 12 },
        "children": [
          { "type": "text", "text": "Build status",
            "style": { "font_size": 36, "font_weight": "bold" } },
          { "type": "text", "text": "main: 23 commits ahead — last build green 2h ago.",
            "style": { "font_size": 22 } }
        ]
      },
      { "type": "rect", "x": 660, "y": 18, "width": 120, "height": 36,
        "style": { "fill": "red", "radius": 18 } },
      { "type": "text", "x": 660, "y": 24, "width": 120, "text": "ALERT",
        "style": { "color": "white", "align": "center", "font_size": 22, "font_weight": "bold" } }
    ]
  }
}
```

(Note: on BW devices, the red badge prints black.)

---

## 5. Full-bleed image with overlay text

Image fills the canvas; a semi-shaded box at the bottom carries text on top.

```json
{
  "device_id": "ckxxx",
  "root": {
    "type": "box",
    "layout": "absolute",
    "children": [
      { "type": "image", "image_id": "img_landscape",
        "x": 0, "y": 0, "width": 800, "height": 480, "fit": "cover" },
      {
        "type": "box", "x": 0, "y": 380, "width": 800, "height": 100,
        "layout": "flow", "style": { "padding": 20, "background": "white", "gap": 4 },
        "children": [
          { "type": "text", "text": "Mt. Hood — sunrise, 2026-04-26",
            "style": { "font_size": 26, "font_weight": "bold" } },
          { "type": "text", "text": "EXIF: 1/200 · f/8 · ISO 100 · 35mm",
            "style": { "font_size": 16 } }
        ]
      }
    ]
  }
}
```

---

## Tips

- **Always discover first.** Call `GET /api/agent/devices` and use the
  device's actual `width`/`height`/`colors` when laying out — agents often
  default to 800×480 but the user might have a 480×800 portrait panel.
- **Use containers, not absolute everything.** Absolute is for badges,
  watermarks, ZStack-style overlays. For documents and cards, prefer
  `flow` / `row` / `column` so the layout reflows when content changes.
- **`auto` heights are your friend.** Most boxes can omit height; the
  layout engine envelopes children.
- **Text wraps automatically.** Just provide `width` (or let it inherit
  from a fill container). The renderer wraps at the grapheme level so
  CJK and emoji don't get cut.
- **Keep payloads small.** The screen is 800×480; ~500 nodes is way more
  than you should ever need. If your tree is huge, the design is wrong.
