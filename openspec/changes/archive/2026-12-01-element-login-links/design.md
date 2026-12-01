## Context

- See proposal.md, Findings, for how Zen, the portal and GIO decide a scheme has a handler.
- `~/.local/share/applications` is shared by Home Manager (the Element entry from element-keyring), the user's own entries (Emacs, Blender, Steam shortcuts), and distrobox exports (`nix-dev.zed.Zed.desktop`). Its `mimeinfo.cache` (31 Oct) has the shape `update-desktop-database` writes and covers every entry with `MimeType=` except Element's.
- `update-desktop-database` exists on the host (`/usr/bin`) but not necessarily in the container, where `home-manager switch` runs; nixpkgs has it in `desktop-file-utils` 0.28.
- The repo's activation steps use `lib.hm.dag.entryAfter` (`vicinaeImport` in `shell.nix`), and file hooks use `onChange` (`lock.nix`, `hyprland.nix`).

## Goals / Non-Goals

**Goals:**
- GIO, and with it the portal, sees the MIME types and schemes of every entry Home Manager puts in `~/.local/share/applications`, from a fresh profile on.

**Non-Goals:**
- Owning `mimeapps.list` or choosing default apps.
- Zen's portal settings (`widget.use-xdg-desktop-portal.*`); they're at their defaults and already go through the portal.

## Decisions

### D1: Regenerate the user directory's cache on every activation

`home.activation.desktopDatabase = lib.hm.dag.entryAfter [ "linkGeneration" ]` runs `run ${pkgs.desktop-file-utils}/bin/update-desktop-database` on `${config.xdg.dataHome}/applications`, if that directory exists.

- After `linkGeneration`, so the cache sees the entries of the generation being activated.
- Every activation rather than `onChange` of the Element entry: the cache is shared, and if anything rewrites it without the entry, or it is deleted, the next switch repairs it. It is a few milliseconds for a directory of 20 files.
- From Nix by store path, so it runs the same in the container and on the host; `run` keeps it quiet under `--dry-run`.
- **Alternatives:** `onChange` on `xdg.dataFile."applications/im.riot.Riot.desktop"` (repairs only when the entry changes); a static `mimeinfo.cache` from Home Manager (would take the file from distrobox and the user's own entries); `xdg.mimeApps` defaults (see proposal).

## Risks / Trade-offs

- [The cache lists other tools' entries, so their MIME types become visible to GIO if they weren't] → Today every other entry with `MimeType=` is already in the cache; regenerating it adds only Element. Later entries get registered like on any desktop that runs `update-desktop-database`.
- [GIO in the running portal doesn't notice the new cache] → GIO monitors the application directories and reloads on change; checked by asking the portal after the switch, without restarting it.
