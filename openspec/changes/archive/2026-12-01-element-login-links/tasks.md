## 1. Cache regeneration

- [x] 1.1 In `desktop/session.nix`, after the Element desktop entry, add `home.activation.desktopDatabase = lib.hm.dag.entryAfter [ "linkGeneration" ]` running `run ${pkgs.desktop-file-utils}/bin/update-desktop-database` on `${config.xdg.dataHome}/applications` when it exists, commented: GIO, and the portal that Zen asks, only take MIME registrations from a directory's `mimeinfo.cache`, so the Element entry that shadows the flatpak's would otherwise hide its scheme handlers (element-login-links D1). After `home-manager switch`, `~/.local/share/applications/mimeinfo.cache` has `x-scheme-handler/element` and `x-scheme-handler/io.element.desktop` with `im.riot.Riot.desktop`, and its other lines are unchanged
- [x] 1.2 Without restarting the portal, `gio mime x-scheme-handler/io.element.desktop` names `im.riot.Riot.desktop` as default, and `OpenURI.SchemeSupported` on `org.freedesktop.portal.Desktop` returns `(true,)` for `io.element.desktop` and `element`
- [x] 1.3 Run `home-manager switch` again: 1.2 still holds

## 2. In Zen

- [x] 2.1 Clicking `io.element.desktop:/vector/webapp/` on a `data:text/html` page in Zen offers to open Element or opens it, and the console has no "unknown protocol" message
- [x] 2.2 Log out of Element and log in again: after confirming on the homeserver's page, Element is logged in, without copying the redirect
- [x] 2.3 `openspec validate element-login-links --strict` passes

## Workflow follow-up

- Archive the change, which adds "Element links open in Element" to `hyprland-session`, then commit and push.
