# Home Assistant config

## Hardware

- **HA Connect ZBT-2**: Thread border router (OTBR app). Matter-over-Thread
  devices: GRILLPLATS plug, BILRESA remotes and scroll wheels, ALPSTUGA air
  quality monitors.
- **Sonoff Zigbee dongle**: ZHA coordinator (lights).
- **ESPSomfy-RTS**: RF bridge for the three Somfy blinds.
- **No DIRIGERA hub**: IKEA Matter devices pair directly via the ZBT-2.

If the ZBT-2 dies, Matter devices need re-pairing (Thread credentials live on
the radio). If the Sonoff dongle dies, the ZHA backup (`zigbee.db`) lets a
same-model replacement take over without re-pairing.

## Layout

```
configuration.yaml        entry point
automations/              YAML automations (read-only in the UI)
  air_quality.yaml        CO2 airing reminders
  presence.yaml           everyone away → lights off, AC-off button
automations.yaml          automations created in the UI editor
scripts/scenes.yaml       movie mode + revert
packages/                 one file per feature: helpers, template sensors, scripts
  blinds_climate.yaml     wind/sun decision sensors, override flags, resume script
  climate_ac.yaml         AC helpers, ac_running, session energy, goodnight script
  status_sensors.yaml     air quality / printer / lights-on status sensors
  washing_machine.yaml    washing machine status sensors
custom_templates/         Jinja macros shared by template sensors
                          (status.jinja: thresholds, blinds.jinja: shading)
themes/misty_forest.yaml  theme
dashboards/               YAML-mode dashboards (home, climate, laundry, lights)
```

Read `DESIGN.md` before making structural changes.

## Configured outside YAML (UI / .storage)

- **BILRESA remotes**: handled by the
  [IKEA BILRESA](https://github.com/Vituhlos/ha-ikea-bilresa) integration's
  **Control bindings** (Settings → Devices & services → IKEA BILRESA).
  Bindings can only target lights and switches, so living-room button 2 (which
  runs scripts) is the one YAML automation, `automations/remote_bilresa.yaml`,
  and it uses the integration's own `ikea_bilresa.*` triggers. Core Matter
  still only reports a batched press count after scrolling stops
  ([core#159035](https://github.com/home-assistant/core/issues/159035)), so
  the integration is still needed for live dimming.
  - Bedroom wheels (Hanni, Flo), channel 1: scroll dims `light.bedroom_lights`,
    a single press toggles it, a double press toggles `light.ambient_light_bed`,
    and a hold toggles `light.bedroom_all` (both together).
  - Living-room dual button: button 1 toggles `light.living_room_lights`
    (instant press). Button 2: a single press runs `script.movie_mode`, a
    double press runs `script.movie_mode_revert`.
- **Adaptive Lighting** (Marketplace, basnijholt/adaptive-lighting):
  circadian brightness and colour for all 12 individual bulbs, set up in the UI
  (instance "Home", `switch.adaptive_lighting_home`). Range 25–100 % and
  2200–3000 K. "Adapt only on bare turn-on" is on: plain switch-ons (Bilresa
  bindings, dashboard, groups) get circadian values, while switch-ons with
  explicit values (movie mode) keep them and mark the light as manually
  controlled until it's switched off. `script.movie_mode_revert` clears that
  mark and applies the circadian values. **After changing its options, restart
  HA.** On 2026-12-05 the old instance kept running beside the new one, and the
  two targets alternated every 90 s; a reload didn't stop it.
- **Light groups**: Bedroom / Living Room / Kitchen Lights and Bedroom All are
  UI group helpers.
- **ALPSTUGA clock**: relies on the Matter Server app's native time sync
  (≥ 9.1, `time_sync: auto`). The custom `matter_time_sync` integration was
  removed on 2026-12-04 to test this. ALPSTUGA firmware 1.0.26 has been
  reported to reject native sync, so if the clocks drift, reinstall it from the
  Marketplace.
- **Frontend cards**: decluttering-card and card-mod come from Settings →
  Marketplace (formerly HACS).
- **Homelab** (`packages/homelab.yaml`, `automations/homelab.yaml`, Homelab
  dashboard):
  - TrueNAS via the TrueNAS CE integration, with a read-only API key.
  - Mealie via the built-in integration (`packages/mealie.yaml`).
  - Router (`openwrt.lan`, TP-Link Archer AX23 on OpenWrt 25.12) via
    FaserF/ha-openwrt, logged in as the read-only rpcd user `homeassistant`.
    Its permission file and setup script are in `openwrt/`; re-run the script
    after a factory reset.
  - LED night mode: `openwrt/leds-night.sh` switches the LEDs off from 22:00 to
    07:00. It's installed as `/usr/bin/leds-night` on the router (crontab,
    rc.local, kept across sysupgrade) and in the homeserver repo for the Pi.
  - Ping checks (UI): `binary_sensor.router_reachable` and
    `binary_sensor.internet_reachable`.
  - Containers: HTTP health checks per service, because pinging the home
    server says nothing about the individual containers.
  - Internet speed: Speedtest Tracker on the homeserver (in its own repo,
    `~/homeserver/compose.yml`), hourly at :17 against pinned Vienna servers,
    read by `packages/speedtest.yaml`. HA's own Speedtest.net and Fast.com
    integrations were removed because their results were unreliable.
  - Router-based presence is deliberately not used. iPhones use randomized Wi-Fi
    addresses and sleep their Wi-Fi; the companion app's presence is better.
