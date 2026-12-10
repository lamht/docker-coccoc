---
status: accepted
date: 2026-12-10
decision-makers: repository maintainers
---

# Use Whisker Menu for a Stable XFCE Panel

## Context and Problem Statement

The custom global AppMenu plugin repeatedly failed to load in the running XFCE panel, even though its package installed during the image build. The supplied LinuxMint XFCE Adjustment configuration uses the standard `whiskermenu` panel plugin and avoids that custom AppMenu dependency. The image should use a panel plugin available from the active Ubuntu base repositories and avoid presenting a plugin-load error on startup.

## Decision

Use `xfce4-whiskermenu-plugin` for the top-panel application launcher, retain the separate bottom tasklist panel, and remove the AppMenu plugin, GTK exporter, and `GTK_MODULES` override. This intentionally uses an application launcher rather than a global menu; menus remain in application windows. Keep existing touch-sized panels and GTK CSS.

## Consequences

- Good, because the plugin is a standard XFCE panel component from Ubuntu's current repositories and avoids the observed load failure.
- Good, because the decision follows the supplied LinuxMint XFCE Adjustment panel configuration.
- Bad, because this does not provide a global active-window menu; application menus remain in their windows.
- Bad, because the top panel shows an application launcher, which differs from the original global-menu screenshot.

## Implementation Plan

- **Affected paths**: `Dockerfile`, `assets/xfce4-panel.xml`, `scripts/desktop-config.sh`
- **Dependencies**: install `xfce4-whiskermenu-plugin`; remove `xfce4-appmenu-plugin` and `appmenu-gtk3-module`.
- **Patterns to follow**: use the Whisker plugin ID `whiskermenu` consistently in panel XML and profile validation.
- **Patterns to avoid**: configuring a panel plugin that has not been verified to load in the base image.

### Verification

- [x] GitHub Actions image build installs `xfce4-whiskermenu-plugin` and publishes successfully (run `48531635471`, commit `2e0ef4e`).
- [x] Panel configuration and profile validation both use `whiskermenu`.
- [ ] On startup, XFCE shows no plugin-loading dialog and the top-panel menu opens.

## Alternatives Considered

- Keep the XFCE AppMenu global menu: rejected for now because the plugin produces a load-failure dialog in the target runtime despite succeeding at package installation.
- Use the default Applications menu plugin: rejected because the supplied Mint XFCE configuration uses Whisker and its touch-friendly menu.

## More Information

Supersedes [Use XFCE AppMenu for the Global Menu](2026-12-10-use-xfce-appmenu-for-the-global-menu.md). Reference: https://samwhelp.github.io/linuxmint-xfce-adjustment/ (panel configuration uses `whiskermenu`). Runtime GUI verification requires deploying the image; no local Docker runtime is available. Revisit if a verified AppMenu build can load in the target XFCE runtime and the global menu remains a requirement.
