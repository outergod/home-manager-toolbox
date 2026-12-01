## Context

- Element is the Flathub flatpak `im.riot.Riot` 1.12.36, installed system-wide. Its launcher `/app/bin/element` passes `"$@"` through to `element-desktop`, so flags given to `flatpak run` reach Electron. There is no flags file it reads.
- Its exported entry, `/var/lib/flatpak/exports/share/applications/im.riot.Riot.desktop`, runs `/usr/bin/flatpak run --branch=stable --arch=x86_64 --command=/app/bin/element --file-forwarding im.riot.Riot @@u %U @@` and handles the `element://` and `io.element.desktop://` schemes.
- `XDG_DATA_DIRS` starts with the flatpak export dirs, but `XDG_DATA_HOME` (`~/.local/share`) comes before all of them, so an entry with the same ID in `~/.local/share/applications` shadows the exported one. `xdg.desktopEntries` installs into the Nix profile, which comes after the flatpak exports, so it wouldn't shadow it.
- Home Manager already owns the overrides for Bitwarden, Synology Drive and `global` as `xdg.dataFile."flatpak/overrides/<id>"` in `session.nix` and `theme.nix`. There is no `im.riot.Riot` override yet, from Home Manager or by hand.
- Element's store (`Store.initialize` and `reallyPrepareSafeStorage` in `app.asar`): with `safeStorageBackendOverride` or `safeStorageBackendMigrate` set, it appends `--password-store=<recorded backend>` before the app is ready. On a start whose backend differs from the recorded one, it sets the override and relaunches. With nothing recorded and an unencrypted backend, it asks for consent; with an encrypted one, it records that.
- Element's `chooseBackend` returns `gnome_libsecret` only if `safeStorage` can encrypt, i.e. the Secret Service is reachable.

## Goals / Non-Goals

**Goals:**
- Reproducible from a fresh profile: the first start already records `gnome_libsecret`, with no manual step that a reinstall would have to repeat.

**Non-Goals:**
- Verifying Element in the GNOME session. GNOME is an emergency fallback that only needs to stay usable for recovery; D1 still points Element at the same store there, untested.
- The Secret portal in the Hyprland session (useful for libsecret-based GTK flatpaks, but a separate change).
- Other Electron apps under Hyprland (Bitwarden, Vesktop); each has its own keyring handling.
- Per-app isolation of secrets. The Secret Service doesn't provide it.

## Decisions

### D1: Talk access to the Secret Service, libsecret pinned to it

The `im.riot.Riot` override gets `[Session Bus Policy] org.freedesktop.secrets=talk` and `[Environment] SECRET_BACKEND=service`.

- `talk` is what makes `safeStorage` able to encrypt in the sandbox at all (Context).
- Inside a flatpak, libsecret stores into a file under `~/.var/app` keyed by the Secret portal whenever that portal is available, which it is in GNOME (`oo7-portal`) and isn't in Hyprland. `SECRET_BACKEND=service` makes libsecret use the Secret Service in both sessions, so the item written in Hyprland is the one GNOME would read. A cheap precaution for the fallback session, not verified there.
- **Alternatives:** the Secret portal only (unavailable in Hyprland, and not shown to be used by Electron's `safeStorage`); `org.freedesktop.secrets` via `--talk-name` set by hand (`flatpak override --user`, which this config would then conflict with).

### D2: Shadow the desktop entry with `--password-store=gnome-libsecret`

`xdg.dataFile."applications/im.riot.Riot.desktop"` copies the exported entry and adds `--password-store=gnome-libsecret` before `--file-forwarding`'s app ID arguments, i.e. after `im.riot.Riot` and before `@@u %U @@`, where flatpak hands them to the command. The same ID keeps it the launcher's single Element entry and the handler for its URL schemes.

- Element's own persistence (Context) then covers starts without the flag, e.g. `flatpak run im.riot.Riot`, or an autostart entry written by Element's "start at login": they relaunch once with the recorded backend.
- **Alternatives:** relying on persistence alone, after a single manual start with the flag (a fresh profile would get the weaker-encryption dialog first; not reproducible); `XDG_CURRENT_DESKTOP=Hyprland:GNOME` in the override (Chromium reads the first known desktop from the list, so it would also behave like GNOME for everything else desktop-dependent); seeding `electron-config.json` (Element owns and rewrites that file).

## Risks / Trade-offs

- [Flathub changes the exported entry (new MIME types, `Exec` flags)] → The shadowing entry keeps the old one. The comment in `session.nix` names where it was copied from, and a diff against the export is a quick check after Element updates.
- [Element can read every item in the Secret Service] → Same as any unsandboxed app on this desktop; accepted. The `login` collection is unlocked at login by `pam_oo7` anyway.
- [`SECRET_BACKEND=service` breaks something else in Element that relies on the portal file backend] → Element uses libsecret only through Chromium's `safeStorage`; verified by Element still reading its session after a restart.
- [Element in the GNOME fallback doesn't find its session] → Untested by choice (Non-Goals). In GNOME, Chromium picks `gnome-libsecret` by itself and the recorded override passes the flag anyway; at worst, logging in again there.

## Migration Plan

Element has no backend recorded and nothing to migrate. Quit Element before `home-manager switch` (overrides take effect at the next start), then start it from the launcher. Rollback: switch to the previous generation. Element then can't reach its recorded backend and shows its "unable to migrate" dialog (`consultUserBackendChangedUnableToMigrate`), which may mean logging in again. That needs the Matrix recovery key, so have it at hand before testing.
