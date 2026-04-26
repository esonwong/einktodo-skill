# einktodo Agent Display API — full reference

Base URL: `https://www.einktodo.com` (override with `$EINKTODO_BASE_URL`)
Auth: `Authorization: Bearer $EINKTODO_API_KEY` on every request. The key
must have **scope = "agent"**.

## Endpoints

### `GET /api/agent/devices`

List devices the key can write to. Bound keys see only their device.

Response:
```json
{
  "devices": [
    {
      "id": "ckxxx",
      "name": "Living Room",
      "width": 800,
      "height": 480,
      "colors": "bw",                          // "bw" | "bwr"
      "display_mode": "todo",                  // "todo" | "agent" | "image"
      "agent_content_updated_at": null,        // ISO 8601 or null
      "last_seen": "2026-04-26T10:30:00Z",     // ISO 8601 or null
      "firmware_version": "v1.4.2"             // string or null
    }
  ]
}
```

### `POST /api/agent/display`

Push a new frame. Switches the device's `display_mode` to `agent` and
upserts the payload. The next device poll renders this content.

Body: a `DisplayPayload` (see schema below).

Response:
```json
{
  "ok": true,
  "updated_at": "2026-04-26T10:31:42Z",
  "device": { "id": "ckxxx", "width": 800, "height": 480, "colors": "bw" }
}
```

### `GET /api/agent/display?device_id=ckxxx`

Read the currently-pushed payload (or `null` if nothing pushed).

### `GET /api/agent/display/preview?device_id=ckxxx`

**Server-side rendered PNG preview** of what the device would currently
display in agent mode.  Use this for local dry-run / iteration: push a
payload, GET this URL, save the bytes, look at the PNG.  Saves ~1–2 minutes
per cycle compared to waiting for the device to poll.

```sh
curl -s -H "Authorization: Bearer $API_KEY" \
  "$BASE_URL/api/agent/display/preview?device_id=ckxxx" \
  -o preview.png
```

Returns PNG bytes with `Content-Type: image/png`.  Read-only — never updates
device state, does not bump `lastSeen`.

### `DELETE /api/agent/display?device_id=ckxxx`

Remove the pushed content and revert `display_mode` to `todo`.

### `POST /api/agent/image`

Multipart upload. PNG or JPEG, ≤ 5 MB, ≤ 2000×2000 px.

```sh
curl -X POST -F "file=@photo.png" \
  -H "Authorization: Bearer $EINKTODO_API_KEY" \
  $EINKTODO_BASE_URL/api/agent/image
```

Response:
```json
{ "image_id": "ab12cd34...", "width": 1024, "height": 768 }
```

### `DELETE /api/agent/image?image_id=ab12cd34`

Removes the R2 object + DB row. Display payloads still referencing the id
will render a dashed placeholder until you push a new payload.

### `GET /api/agent/image/<image_id>`

Returns a presigned R2 URL (5-minute TTL) for previewing the original.

---

## DisplayPayload schema

```ts
type Color = "black" | "red" | "white";

type Position = {
  x?: number;                 // px relative to parent's frame origin
  y?: number;
  width?:  number | "auto" | "fill";
  height?: number | "auto" | "fill";
};

type TextStyle = {
  // Minimum readable font_size on these e-ink panels:
  //   - Latin: ≥ 16
  //   - CJK / mixed CJK: ≥ 18 (and 20+ for body text on BWR — coarser dither)
  // Going below makes content unreadable, especially on BWR. The server
  // doesn't clamp — it's on you.
  font_size?:   number;       // px
  font_weight?: "regular" | "bold";
  font_style?:  "normal" | "italic";
  color?:       Color;
  align?:       "left" | "center" | "right";
  line_height?: number;       // multiplier of font_size, default 1.2
  truncate?:    boolean;      // single-line, ellipsize on overflow
};

type BoxStyle = {
  padding?:    number | [number, number, number, number];
  gap?:        number;
  background?: Color;
  border?:     { width: number; color: Color; radius?: number };
};

type Element =
  | (Position & {
      type: "box";
      layout?: "flow" | "row" | "column" | "absolute";  // default "flow"
      style?: BoxStyle;
      children: Element[];
    })
  | (Position & { type: "text"; text: string; style?: TextStyle })
  | (Position & {
      type: "image";
      image_id: string;
      fit?: "contain" | "cover" | "fill";
    })
  | (Position & {
      type: "rect";
      style?: { fill?: Color; stroke?: { width: number; color: Color }; radius?: number };
    })
  | {
      type: "line";
      x1: number; y1: number; x2: number; y2: number;
      color?: Color;
      width?: number;
    }
  // list = bullet rows.  checked: false (default) renders "○ ", checked: true
  // renders "◉ " before the line.  No strikethrough today.
  | (Position & {
      type: "list";
      items: Array<{ text: string; checked?: boolean }>;
      style?: TextStyle;
    })
  | (Position & { type: "divider"; color?: Color });

type DisplayPayload = {
  device_id?: string;         // omit if API key is bound to one device
  background?: Color;         // canvas fill, default "white"
  root: Element;              // top-level, usually a "box"
};
```

### Layout rules

| layout | default child width | default child height | sizing of `auto` |
|---|---|---|---|
| `flow` (default for `box`) | `"fill"` (parent inner width) | `"auto"` (content) | n/a here |
| `column` | `"auto"` (content-sized) | `"auto"` | content |
| `row` | `"auto"` (content-sized) | `"auto"` | content |
| `absolute` | needs explicit `x`/`y`/sizes | needs explicit | n/a |

`"auto"` on a leaf element (text, image, list) means **shrink-to-content**
capped by the parent's available size:
- `text` measures its longest line without wrapping; if that exceeds the
  parent it wraps.
- `image` uses its intrinsic dimensions, capped at parent.
- `list` uses parent inner width minus the bullet column.

Common pattern — title left, status right inside one row:
```json
{ "type": "box", "layout": "row", "children": [
  { "type": "text", "text": "今日待办", "width": "fill", "style": {"font_size": 32} },
  { "type": "text", "text": "2026-04-26", "style": {"font_size": 24} }
]}
```
The fill child gets all remaining width after the date is sized to its
content.  Multiple `fill` children share the leftover equally.

Any element can write its own `x` / `y` to escape the parent's layout
(mix flow + absolute freely; useful for badges, watermarks).

Render order = tree order. Later siblings paint over earlier — that's how
you build z-stacks. Just put a `box` with `layout: "absolute"` and stack
children.

### Color downgrade

If `device.colors === "bw"`, every `red` becomes `black` at render time.
You can author once for BWR; BW devices still render correctly.

### Limits (server enforces, returns 422)

- Tree depth ≤ 16
- Total nodes ≤ 500
- Total text length ≤ 50 KB
- Image upload ≤ 5 MB, ≤ 2000×2000 px

### Error codes

| HTTP | error | meaning |
|---|---|---|
| 401 | — | Bearer token missing/invalid |
| 403 | `scope_forbidden` | Key isn't agent-scoped |
| 403 | `device_locked` | Bound key tried a different `device_id` |
| 400 | `device_id_required` | User has multiple devices, must specify |
| 400 | `missing_image_id` / `missing_file` | Upload validation |
| 404 | `device_not_found` / `no_device` / `not_found` | Resource missing |
| 413 | `file_too_large` / `image_too_large` | Upload limits |
| 415 | `unsupported_mime` | Only `image/png` / `image/jpeg` |
| 422 | `invalid_payload` | Schema/limit violation; see `reason.code` |
