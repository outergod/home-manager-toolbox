## Why

Element, the Matrix client, can't keep its secrets in the login keyring. It offers only "Use weaker encryption", which stores them obfuscated with a fixed key on disk, or quitting. Its account session and encryption keys should be protected by the same keyring as every other secret on the desktop.

Findings (Element flatpak `im.riot.Riot` 1.12.36, Hyprland session, 1 Dec):
- **Electron picks the keyring by desktop name, and doesn't know Hyprland.** Chromium's `safeStorage` chooses its backend from `XDG_CURRENT_DESKTOP`. `Hyprland` maps to no keyring, so it falls back to `basic_text`, and Element asks for consent to that weaker mode. `--password-store=gnome-libsecret` selects the Secret Service regardless of the desktop.
- **The sandbox can't reach the Secret Service.** Inside `im.riot.Riot`, `NameHasOwner org.freedesktop.secrets` is `false`; the flatpak's session bus policy doesn't list it. The Secret portal isn't available in Hyprland either: `hyprland-portals.conf` only lists `hyprland;gtk`, and `org.freedesktop.portal.Secret` doesn't exist on the portal.
- **The keyring is oo7, not gnome-keyring.** Fedora 45 ships `oo7-daemon` as `org.freedesktop.secrets`, with `pam_oo7` unlocking it at login. It speaks the same Secret Service API, so Electron's `gnome-libsecret` backend works with it. The `login` collection is the default alias and is unlocked.
- **Element remembers the backend once used.** 1.12.36 records the backend in `electron-config.json` (`safeStorageBackend`). If a later start picks a different one, it sets `safeStorageBackendOverride` and relaunches itself with `--password-store` for the recorded backend. No backend is recorded yet, so there is nothing to migrate.

## What Changes

- A Home Manager-owned flatpak override for `im.riot.Riot` lets Element talk to `org.freedesktop.secrets` and pins libsecret inside the sandbox to the Secret Service (`SECRET_BACKEND=service`), so the GNOME fallback would use the same store.
- A Home Manager-owned desktop entry for Element, shadowing the flatpak's exported one, starts it with `--password-store=gnome-libsecret`. The first start then records `gnome_libsecret`, without a consent dialog, and Element's own override keeps later starts on it, including starts that don't go through this entry.
- Not chosen: Element from nixpkgs via Home Manager (still needs the flag, since the desktop name is the same; drops the sandbox; ties security updates to nixpkgs bumps; the session data under `~/.var/app` would need moving); `XDG_CURRENT_DESKTOP=Hyprland:GNOME` in the override (changes every desktop-dependent Chromium behaviour, not just the keyring); adding the Secret portal to `hyprland-portals.conf` (not shown to be used by Electron's `safeStorage`, so it wouldn't fix Element by itself).

## Capabilities

### New Capabilities
<!-- None. -->

### Modified Capabilities
- `hyprland-session`: Element keeps its secrets in the login keyring, without a weaker-encryption prompt, and keeps its session across restarts.

## Impact

- `desktop/session.nix`: new `im.riot.Riot` flatpak override (session bus policy and environment) and an `applications/im.riot.Riot.desktop` entry, next to the Bitwarden and Synology Drive ones. Owned here, so `flatpak override --user im.riot.Riot` would conflict.
- Element gets access to the whole Secret Service, as unsandboxed apps already have; the Secret Service has no per-app separation.
- The desktop entry copies the flatpak's `Exec` and metadata; a Flathub change to its entry won't reach it until updated here.
- No package changes.
