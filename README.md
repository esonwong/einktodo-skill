# einktodo-display (Claude Code skill)

A Claude Code skill that lets Claude push freely-laid-out content to your
[einktodo.com](https://www.einktodo.com) e-ink display.

## Install

```sh
git clone https://github.com/<your-org>/einktodo-skill ~/.claude/skills/einktodo-display
```

That's it — no env vars, no config files to edit by hand.

## First use

Just talk to Claude:

> Show today's standup agenda on my e-ink screen

The skill will notice it doesn't have an API key yet and walk you through it:

1. Claude tells you to open <https://www.einktodo.com/setting/api-key>, click **Create API Key**, pick scope **Agent**, and copy the key.
2. You paste the key back into chat.
3. Claude saves it to `~/.einktodo/config.json` (mode 600) and immediately uses it to discover devices and push your content.

After that, future sessions just work. Nothing else to configure.

## Other things to say

> Push this 3-line poem to my einktodo display, centered

> Put the meeting agenda on my e-ink — left column attendees, right column topics

> Clear my e-ink screen

## Config storage

`~/.einktodo/config.json` holds the credentials Claude saved for you:

```json
{
  "api_key": "ck...",
  "base_url": "https://www.einktodo.com",
  "device_id": "cmof..."
}
```

You can edit it directly, or use `scripts/save-config.sh` to update individual fields:

```sh
~/.claude/skills/einktodo-display/scripts/save-config.sh --base-url https://preview.einktodo.com
~/.claude/skills/einktodo-display/scripts/save-config.sh --reset   # start over
```

See [`reference/api.md`](reference/api.md) for the full API and
[`reference/examples.md`](reference/examples.md) for layout patterns.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `401 Unauthorized` | Key wrong or revoked. Run `save-config.sh --reset` and let Claude re-prompt. |
| `403 scope_forbidden` | Created a Legacy-scope key by mistake. Make a new Agent-scope one. |
| `404 device_not_found` | Stale `device_id` in config. `save-config.sh --device-id <new>` or just remove the line. |
| Screen doesn't update | Devices poll every ~1–2 minutes; wait or press the device button to force refresh. |
| Red shows as black | Device is BW-only (`colors: "bw"`). Use a BWR panel for red. |
