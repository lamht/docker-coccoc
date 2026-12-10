---
status: superseded by [Use Whisker Menu for a Stable XFCE Panel](2026-12-10-use-whisker-menu-for-a-stable-xfce-panel.md)
date: 2026-12-10
decision-makers: repository maintainers
---

# Use XFCE AppMenu for the Global Menu

## Context and Problem Statement

The XFCE top panel used to show the Applications launcher, but the intended desktop layout requires the active application's menu in a global menu panel. The image is built from the rolling `lscr.io/linuxserver/webtop:ubuntu-xfce` base, so menu integration packages must be available from that base's Ubuntu repositories. The initial build confirmed that the GTK2 exporter package is no longer available.

## Decision

Use `xfce4-appmenu-plugin` as the top-panel global menu, configure the panel plugin ID as `appmenu-xfce`, install the GTK3 exporter `appmenu-gtk3-module`, and set `GTK_MODULES=appmenu-gtk-module`. Do not install the GTK2 exporter. This decision does not change the bottom tasklist or touch-target sizing.

## Consequences

- Good, because the top panel displays application menus instead of an Applications launcher.
- Good, because the GTK3 exporter and panel plugin come from the base image's package repositories.
- Bad, because GTK2 applications and applications that do not export an AppMenu will not provide menus through this panel.
- Bad, because the base image tracks a rolling Ubuntu release; future package changes can break the image build.

## Implementation Plan

- **Affected paths**: `Dockerfile`, `assets/xfce4-panel.xml`, `scripts/desktop-config.sh`
- **Dependencies**: install `xfce4-appmenu-plugin` and `appmenu-gtk3-module`; do not install unavailable `appmenu-gtk2-module`.
- **Patterns to follow**: install Ubuntu packages in the existing `apt-get install --no-install-recommends` block; use the panel plugin ID consistently in XML and profile validation.
- **Patterns to avoid**: substituting the Applications launcher for the global menu or silently falling back when required packages are unavailable.

### Verification

- [x] The Docker image build and publish workflow succeeds (run `48528764205`, commit `94f0269`).
- [x] The panel XML uses `appmenu-xfce`, and the profile configuration validates the same plugin ID.
- [x] The profile smoke check preserves unrelated settings and CSS while applying the managed panel configuration.

## Alternatives Considered

- Keep the Applications launcher: rejected because it opens an application list and does not show the active application's menu.
- Build or source the GTK2 exporter externally: rejected because the current supported desktop applications use GTK3 and adding an external package source or custom build increases maintenance.

## More Information

Implemented in commits `9ff8163` and `94f0269`. Revisit if the Ubuntu base removes the GTK3 exporter or XFCE AppMenu plugin, or if the desktop changes to a toolkit that cannot export menus through AppMenu.
