---
name: einktodo-display
description: Push freely-laid-out content (text, lists, images, shapes) to the user's einktodo e-ink display. Use when the user asks to "show on my e-ink", "display on the einktodo", "push to my e-ink screen", "show on the einktodo display", "send to my einktodo", or anything that involves writing content to a physical e-ink screen via einktodo.com. Also use when they ask you to put a daily summary, meeting agenda, AI-generated note, or similar onto the device.
---

# einktodo-display

Use this skill to render arbitrary content on the user's einktodo.com e-ink screen. The display is updated by POSTing a JSON payload describing a tree of layout elements; the einktodo server renders it server-side and the device picks it up on its next poll (typically within 1–2 minutes).

## Credentials

Saved at `~/.einktodo/config.json` after first-time setup. Schema:

```json
{
  "api_key": "ck...",                  // agent-scope, required
  "base_url": "https://www.einktodo.com",
  "device_id": "cmof...",              // optional, skips discovery if set
  "legacy_api_key": "cm00..."          // optional, only needed to fetch user's todos
}
```

Only `api_key` is required. `base_url` defaults to `https://www.einktodo.com`. `device_id` is optional — if set, skips device discovery. `legacy_api_key` is **only** needed when the agent has to read the user's actual todo list (see "Pulling the user's actual todos" below); skip it if all you do is push pre-composed content.

### When the config file is missing or `api_key` is absent

Don't ask the user to fiddle with env vars or files. Walk them through it inline:

1. Tell them to open <https://www.einktodo.com/setting/api-key>, click **Create API Key**, pick scope **Agent**, copy the key string.
2. Wait for them to paste it back into chat.
3. Save it yourself with the helper:

   ```sh
   bash "$CLAUDE_SKILL_DIR/scripts/save-config.sh" --api-key "<paste>" [--base-url "<url>"] [--device-id "<id>"]
   ```

   (If `$CLAUDE_SKILL_DIR` isn't set, use the directory this `SKILL.md` lives in.)

4. Confirm by running discovery (step 1 of the workflow below) and surfacing the device list.

For subsequent sessions just load the config:

```sh
read_config() {
  jq -r ".$1 // empty" ~/.einktodo/config.json 2>/dev/null
}
API_KEY=$(read_config api_key)
BASE_URL=$(read_config base_url)
BASE_URL=${BASE_URL:-https://www.einktodo.com}
DEVICE_ID=$(read_config device_id)
LEGACY_API_KEY=$(read_config legacy_api_key)  # may be empty
```

If `~/.einktodo/config.json` exists but `api_key` is empty, treat it as missing and re-walk the user through step 1.

## Required workflow

**Always do step 1 first**, before composing any payload. The device's pixel dimensions and color capability decide what layout is sensible — pushing 800×480 to a 480×800 portrait screen, or red blocks to a black-and-white panel, will look broken.

### Self-signed dev / staging caveat

If `base_url` is anything other than `https://www.einktodo.com` (i.e. a private
IP, a `localhost` tunnel, or a self-signed HTTPS dev box), add `-k` to **every**
curl invocation in the steps below — otherwise curl exits non-zero with no
visible error and you'll burn cycles wondering why nothing happens. Detect this
once and pass `-k` consistently:

```sh
[[ "$BASE_URL" =~ ^https://www\.einktodo\.com ]] && CURL_INSECURE="" || CURL_INSECURE="-k"
```

### 1. Discover devices

```sh
curl -s -H "Authorization: Bearer $API_KEY" "$BASE_URL/api/agent/devices"
```

Returns:
```json
{
  "devices": [
    {
      "id": "ckxxx...",
      "name": "Living Room",
      "width": 800,
      "height": 480,
      "colors": "bw",
      "display_mode": "todo",
      "agent_content_updated_at": null,
      "last_seen": "2026-04-26T10:30:00Z",
      "firmware_version": "v1.4.2"
    }
  ]
}
```

If multiple devices come back and the user hasn't said which to target, ask. If only one comes back, persist its id back to config so future runs skip the round trip:

```sh
bash "$CLAUDE_SKILL_DIR/scripts/save-config.sh" --device-id "<id>"
```

### 2. (Optional) Upload images

Images are referenced by id in a payload's `image` element. PNG/JPEG up to 5 MB and 2000×2000:

```sh
curl -s -X POST -H "Authorization: Bearer $API_KEY" \
  -F "file=@/path/to/photo.png" \
  "$BASE_URL/api/agent/image"
# → {"image_id":"...","width":1024,"height":768}
```

### 3. Push the display payload

```sh
curl -s -X POST \
  -H "Authorization: Bearer $API_KEY" \
  -H "Content-Type: application/json" \
  -d @payload.json \
  "$BASE_URL/api/agent/display"
```

`payload.json` is a `DisplayPayload` (see `reference/api.md` for the full schema). Minimum form:
```json
{
  "device_id": "ckxxx...",
  "root": { "type": "text", "text": "Hello world" }
}
```

Omit `device_id` if the API key is bound to one device or the user only has one.

### 4. Clear (revert to todo view)

```sh
curl -s -X DELETE -H "Authorization: Bearer $API_KEY" \
  "$BASE_URL/api/agent/display?device_id=ckxxx"
```

### 5. Preview before pushing (skip device polling lag)

The device polls every ~1–2 minutes — testing layout changes by waiting for
the next poll burns cycles fast. Use the server-side preview endpoint to dry
run instead:

```sh
curl -s $CURL_INSECURE -H "Authorization: Bearer $API_KEY" \
  "$BASE_URL/api/agent/display/preview?device_id=ckxxx" \
  -o /tmp/preview.png
# Now inspect /tmp/preview.png with the Read tool to see exactly what the
# device will render.
```

Recommended workflow: push (step 3) → preview (step 5) → adjust → push again.
The device will still pick up your final version on its next poll — preview
just lets you iterate without waiting.

## Pulling the user's actual todos as a data source

`/api/agent/*` is for **rendering** content; it doesn't expose the user's
todo list. If the user says "show my todos on the e-ink", you also need to
fetch them separately. The path:

```sh
# Note: different auth header (X-API-Key, not Authorization: Bearer)
# AND requires a key with scope = "legacy" (NOT the agent-scoped key above).
curl -s $CURL_INSECURE -H "X-API-Key: $LEGACY_API_KEY" \
  "$BASE_URL/api/developer/todo?completed=false&limit=200"
```

Returns:
```json
{
  "data": [
    { "id": "...", "title": "...", "completed": false,
      "dueDate": "2026-04-26T...", "provider": "einktodo", ... }
  ],
  "meta": { "page": 1, "limit": 200, "total": 12, "totalPages": 1 }
}
```

If the user only has an agent-scope key configured, they'll get
`403 scope_forbidden` here. Tell them to create a second key with scope
"Legacy" at `<base_url>/setting/api-key`, then save it via:
```sh
bash "$CLAUDE_SKILL_DIR/scripts/save-config.sh" --legacy-api-key "<paste>"
```
(Reads back as `legacy_api_key` in `~/.einktodo/config.json`.)

## Composing payloads

The element tree gives free layout, not just stacked-blocks markdown. A `box` element is a container with a `layout` mode:

- `flow` (default): top-down, child width fills container — best for documents
- `column`: vertical stack, gap between children, content-sized children
- `row`: horizontal stack, gap between children
- `absolute`: children must specify `x`/`y`; ignores gap

You can also put `x` / `y` on **any** element to override its placement (mix flow + absolute freely).

Style system:
- **Text:** `font_size`, `font_weight: "bold"`, `font_style: "italic"`, `color: "black" | "red" | "white"`, `align`, `line_height`, `truncate`
- **Box:** `padding` (number or `[t, r, b, l]`), `gap`, `background`, `border: { width, color, radius }`
- **Image:** `fit: "contain" | "cover" | "fill"`
- **Rect:** `style: { fill, stroke: { width, color }, radius }`
- **Line:** `x1`, `y1`, `x2`, `y2`, `color`, `width`

Color downgrade: on `colors: "bw"` devices, `red` is rendered as `black`.

See `reference/examples.md` for 5 worked examples covering common layouts (document, two-column, image card, alert badge, full-bleed image with overlay text).

## Error responses

The endpoint returns JSON with an `error` code on failures:

| HTTP | error code | meaning |
|---|---|---|
| 401 | — | Bearer token missing/invalid (re-run setup) |
| 403 | `scope_forbidden` | Key isn't agent-scoped (recreate as Agent) |
| 403 | `device_locked` | Bound key tried to target a different device |
| 400 | `device_id_required` | User has multiple devices; must specify |
| 404 | `device_not_found` / `no_device` | Device id wrong or no devices registered |
| 422 | `invalid_payload` | Schema/limits failed (see `reason`) |
| 413 | `file_too_large` / `image_too_large` | Image upload size limits |
| 415 | `unsupported_mime` | Image upload type (only png/jpeg) |

Limits: payload tree depth ≤ 16, ≤ 500 nodes, ≤ 50 KB total text. Image ≤ 5 MB, ≤ 2000×2000 px.

## When NOT to use this skill

- The user asks about their todo list (use the einktodo todo API or just the website).
- The user asks about iOS/firmware behavior — that's not in scope; redirect to the einktodo docs.
- The user wants the agent display *removed/cleared* — that's a `DELETE`, do it directly without going through the rest of the workflow.
