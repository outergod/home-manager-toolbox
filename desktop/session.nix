{ config, lib, pkgs, ... }:

let
  # uwsm's session target for hyprland-uwsm.desktop. GNOME never reaches it,
  # so everything bound here stays out of the fallback session (D3).
  target = "wayland-session@hyprland.desktop.target";

  # Enables an image-provided unit for the Hyprland session only. The image
  # unit stays the source of truth.
  #
  # The drop-in orders the unit after the target explicitly. Otherwise the
  # target is implicitly ordered after the units it wants, which, with the
  # image units' After=graphical-session.target and uwsm's
  # Before=graphical-session.target, is a cycle that breaks `uwsm stop`.
  wantImageUnit = unit: {
    "systemd/user/${target}.wants/${unit}".source =
      config.lib.file.mkOutOfStoreSymlink "/usr/lib/systemd/user/${unit}";
    "systemd/user/${unit}.d/session.conf".text = ''
      [Unit]
      After=${target}
      PartOf=${target}
    '';
  };
in
{
  # Bitwarden's copy buttons only reach the clipboard from an X11 window:
  # Hyprland withholds Wayland data-control from flatpaks, and the X11
  # fallback needs a focused X11 window. Sharp at scale 2 like other X11 apps
  # (env-hyprland). Explicit, because the launcher's own choice will move to
  # Wayland upstream. Owned here, so `flatpak override --user
  # com.bitwarden.desktop` would conflict.
  #
  # Since 2026.10 Bitwarden registers its tray icon as
  # org.freedesktop.StatusNotifierItem-<pid>-1, which the flatpak's own policy
  # doesn't let it own (journal: "Failed to get the ownership of
  # org.freedesktop.StatusNotifierItem-2-1: ServiceUnknown"). 2 is the app's
  # PID inside the sandbox. Exact name, since flatpak only takes `.*`
  # wildcards on dot-separated segments.
  xdg.dataFile."flatpak/overrides/com.bitwarden.desktop".text = ''
    [Environment]
    DISPLAY_MODE=X11

    [Session Bus Policy]
    org.freedesktop.StatusNotifierItem-2-1=own
  '';

  # Synology Drive is an X11 Qt app, and XWayland doesn't scale X11 apps
  # (hypr/general.lua), so Qt does.
  xdg.dataFile."flatpak/overrides/com.synology.SynologyDrive".text = ''
    [Environment]
    QT_SCALE_FACTOR=2
  '';

  # Element keeps its secrets through Electron's safeStorage, which needs the
  # Secret Service (oo7-daemon); the sandbox can't reach it otherwise.
  # libsecret is pinned to it, so the GNOME session, where the Secret portal
  # exists, uses the same store instead of a file in ~/.var/app
  # (element-keyring D1). Owned here, so `flatpak override --user
  # im.riot.Riot` would conflict.
  xdg.dataFile."flatpak/overrides/im.riot.Riot".text = ''
    [Session Bus Policy]
    org.freedesktop.secrets=talk

    [Environment]
    SECRET_BACKEND=service
  '';

  # Electron picks its keyring by desktop name and maps Hyprland to none, so
  # Element would fall back to weaker encryption. This shadows the flatpak's
  # exported entry (XDG_DATA_HOME comes first) with the keyring selected.
  # Element records the backend on first start and selects it itself on later
  # starts, however launched (element-keyring D2). Copied from
  # /var/lib/flatpak/exports/share/applications/im.riot.Riot.desktop; diff
  # against it after Element updates.
  xdg.dataFile."applications/im.riot.Riot.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Element
    Comment=A Matrix-based instant messaging client
    Icon=im.riot.Riot
    Exec=/usr/bin/flatpak run --branch=stable --arch=x86_64 --command=/app/bin/element --file-forwarding im.riot.Riot --password-store=gnome-libsecret @@u %U @@
    Categories=Network;InstantMessaging;Chat;VideoConference;
    MimeType=x-scheme-handler/element;x-scheme-handler/io.element.desktop;
    StartupWMClass=element
    Keywords=Matrix;matrix.org;chat;irc;communications;talk;riot;vector;
    X-Flatpak=im.riot.Riot
  '';

  # GIO, and with it the portal that flatpak browsers ask about link schemes,
  # takes MIME registrations only from a directory's mimeinfo.cache. Without
  # it, the Element entry above would hide the flatpak's handlers for
  # element:// and io.element.desktop: links, including the login redirect
  # (element-login-links D1). The directory is shared, so the cache is
  # rebuilt from all of its entries.
  home.activation.desktopDatabase = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    applications=${lib.escapeShellArg "${config.xdg.dataHome}/applications"}
    if [[ -d $applications ]]; then
      run ${pkgs.desktop-file-utils}/bin/update-desktop-database "$applications"
    fi
  '';

  # The Steam runtime probes the IBus portal at every start. IBus doesn't run
  # in Hyprland, so the portal exits with an error, and the failed unit shows
  # up as a notification. The request still fails, just quietly. In GNOME,
  # where IBus runs, the portal works as before. User service files take
  # precedence over /usr/share/dbus-1/services.
  xdg.dataFile."dbus-1/services/org.freedesktop.portal.IBus.service".text =
    let
      portal = pkgs.writeShellScript "ibus-portal" ''
        /usr/libexec/ibus-portal "$@" || exit 0
      '';
    in
    ''
      [D-BUS Service]
      Name=org.freedesktop.portal.IBus
      Exec=${portal}
    '';

  # HM binds its desktop services (hypridle, shells, launchers, ...) to this.
  wayland.systemd.target = target;

  xdg.configFile = lib.mkMerge [
    (wantImageUnit "hyprpolkitagent.service")
    (wantImageUnit "hypridle.service")
    {
      # Sourced by uwsm's environment preloader for the Hyprland session only.
      # The cursor is the desktop's (theme.nix).
      "uwsm/env-hyprland".text = ''
        export XCURSOR_THEME=${config.desktop.theme.cursor.name}
        export XCURSOR_SIZE=${toString config.desktop.theme.cursor.size}

        # XWayland doesn't scale X11 apps (hypr/general.lua), so X11 GTK and
        # CEF apps such as Steam scale themselves. Both monitors are at
        # scale 2, so Wayland GTK apps are unaffected.
        export GDK_SCALE=2

        # The image points apps at IBus, which doesn't run in Hyprland.
        # Chromium-based flatpaks then fail to start its portal, and every
        # failure shows up as a notification. Compose works through xkb.
        unset QT_IM_MODULE QT_IM_MODULES XMODIFIERS
      '';

      # Synology Drive's own start-on-login setting writes no autostart entry
      # when run as a flatpak (D12). Same command as its exported entry.
      "autostart/com.synology.SynologyDrive.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=Synology Drive Client
        Exec=/usr/bin/flatpak run --branch=stable --arch=x86_64 --command=synology-drive com.synology.SynologyDrive start
        Icon=com.synology.SynologyDrive
        X-Flatpak=com.synology.SynologyDrive
      '';
    }
  ];
}
