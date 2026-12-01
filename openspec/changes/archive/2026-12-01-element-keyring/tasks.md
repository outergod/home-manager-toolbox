## 1. Override and desktop entry

- [x] 1.1 In `desktop/session.nix`, next to the Bitwarden override, add `xdg.dataFile."flatpak/overrides/im.riot.Riot"` with `[Session Bus Policy] org.freedesktop.secrets=talk` and `[Environment] SECRET_BACKEND=service`, commented: Electron's keyring backend needs the Secret Service (oo7-daemon), which the sandbox can't reach otherwise; libsecret pinned to it so the GNOME session, where the Secret portal exists, uses the same store (D1); owned here, so `flatpak override --user` would conflict. After `home-manager switch`, `flatpak override --user --show im.riot.Riot` lists both, and `flatpak run --command=gdbus im.riot.Riot call --session -d org.freedesktop.DBus -o /org/freedesktop/DBus -m org.freedesktop.DBus.NameHasOwner org.freedesktop.secrets` returns `(true,)`
- [x] 1.2 In `desktop/session.nix`, add `xdg.dataFile."applications/im.riot.Riot.desktop"`: the exported entry from `/var/lib/flatpak/exports/share/applications/im.riot.Riot.desktop` with `--password-store=gnome-libsecret` between `im.riot.Riot` and `@@u %U @@`, commented with why (Electron maps `XDG_CURRENT_DESKTOP=Hyprland` to no keyring) and where it was copied from, so a Flathub change to the export can be diffed against it (D2). After `home-manager switch`, `~/.local/share/applications/im.riot.Riot.desktop` exists, Vicinae lists Element once, and `xdg-mime query default x-scheme-handler/element` is `im.riot.Riot.desktop`

## 2. First start in Hyprland

- [x] 2.1 With the Matrix recovery key at hand and Element not running (`flatpak ps` doesn't list it), start Element from Vicinae. No unsupported-keyring or weaker-encryption dialog appears, and `~/.var/app/im.riot.Riot/config/Element/electron-config.json` has `"safeStorageBackend": "gnome_libsecret"`
- [x] 2.2 `secret-tool search --all application Element` shows Element's "Chromium Safe Storage" item (`chrome_libsecret_os_crypt_password_v2`) in the `login` collection, and `~/.var/app/im.riot.Riot/data/keyrings` doesn't exist
- [x] 2.3 Log in or verify the session as needed; messages, including encrypted rooms, are readable

## 3. Restarts

- [x] 3.1 Quit Element (`flatpak kill im.riot.Riot`) and start it with `flatpak run im.riot.Riot`, without the flag. It opens logged in with readable messages and no dialog, after at most one self-relaunch, and `electron-config.json` then has `"safeStorageBackendOverride": true`
- [x] 3.2 Quit and start it again from Vicinae: logged in, no dialog
- [x] 3.3 `openspec validate element-keyring --strict` passes

## Workflow follow-up

- Archive the change once the checks above pass, which adds "Messenger secrets in the login keyring" to `hyprland-session`.
