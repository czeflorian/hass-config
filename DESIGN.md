# DESIGN

The decisions behind this config. Keep this file in sync with the code.

## North star

**Logic in the backend, display in the dashboard.** If a card has to decide
something from a value (a threshold, a state mapping, a colour), that decision
belongs in a template sensor in `packages/`. The dashboard shows the result.

## Status vocabulary

Every `*_status` sensor emits one of these words. The `status_tile` and
`status_text_tile` decluttering templates map each word to a theme colour:

| Status | Colour | Use for |
|--------|--------|---------|
| `good`, `active` | `--success-color` | In range; running |
| `moderate` | `--warning-color` | Needs attention |
| `poor`, `low`, `hazardous` | `--error-color` | Out of range; depleted; dangerous |
| `idle` | `--secondary-text-color` | Off or standby |
| `unavailable` (or anything else) | `--disabled-text-color` | Source missing |

A status sensor that needs display text exposes a `text` attribute, which
`status_text_tile` shows (`state_content: text`). Threshold macros shared by
several sensors live in `custom_templates/status.jinja`.

Check for missing data with `has_value()` or `| float(none)` before doing any
maths. Never fall back to `float(0)` for display data, because that shows 0 in
green instead of "unavailable".

## Dashboards

- **Native cards first.** Use tile (with features), heading and markdown
  cards. Mushroom was removed in Nov 2026 because native tiles now cover
  everything it was used for.
- **The only custom cards** are decluttering-card and card-mod. Both are used
  together for one job: colouring a tile by a status sensor (`--tile-color`).
- **Sections grid:** a section has 12 columns, or 24 with `column_span: 2`.
  Tiles default to 6. decluttering-card has no size of its own, so every
  instance needs `grid_options:`.
- **No per-card styling.** The theme sets the card radius, border and
  background. Don't add card_mod blocks for looks.

## Theme

See the header of `themes/misty_forest.yaml`. In short: HA's newer
components read the `--ha-color-{primary,neutral,orange}-05…95` palette, not
`primary-color`, so the theme overrides that palette and a small set of
classic variables. Never pin individual `ha-color-fill-*`, `wa-*`, `mdc-*` or
`md-sys-*` tokens, and never hand-write `rgb-*` values.

## Automations

- YAML automations in `automations/` (read-only in the UI). `automations.yaml`
  stays included so the UI editor can still create automations.
- **Manual-override detection (blinds):** ESPSomfy-RTS events carry
  `source: remote` for physical remote presses and `source: internal` for HA
  commands, so no "automation is moving" flags or context tricks are needed.
- **One RF transmitter:** all blind commands come from a single automation or
  script, 1 s apart, never from several automations racing each other.
- **AC safety:** `binary_sensor.ac_running` (climate mode OR plug power) is
  the single source of truth. The left living-room blind never moves while it
  is on, because the coolant hose runs through that window.
- **Remotes:** BILRESA controls use the IKEA BILRESA integration's GUI
  bindings (see README). Only actions a binding can't do (running scripts)
  get a YAML automation, and that automation uses the integration's
  `ikea_bilresa.*` triggers rather than raw event-entity state triggers.

## Things on the radar

- Mobile layout check of the native-tile dashboards.
- The core Matter MultiPressOngoing fix
  ([core#159035](https://github.com/home-assistant/core/issues/159035)). If
  it lands, re-check whether ha-ikea-bilresa is still needed.
