# Android games from Waydroid, played through scrcpy with the controller
# forwarded as a UHID gamepad. See
# openspec/changes/guardian-tales-launcher/design.md.
{ config, lib, pkgs, ... }:

let
  app = "com.kakaogames.gdts";
  icon = "${config.xdg.dataHome}/waydroid/data/icons/${app}.png";

  # scrcpy 4.1 adds every gamepad connected at startup twice: once from
  # its own enumeration, once from SDL3, which reports them too. Android
  # then gets a second, idle pad. Not fixed upstream as of 5.0.1:
  # https://github.com/Genymobile/scrcpy/issues/7187
  scrcpy = pkgs.scrcpy.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./scrcpy-gamepad-added-once.patch ];
  });

  # Runs on the host: waydroid, systemd-run, notify-send and coreutils come
  # from /usr/bin, after the runtimeInputs on PATH (D1).
  guardian-tales = pkgs.writeShellApplication {
    name = "guardian-tales";
    runtimeInputs = [ pkgs.android-tools scrcpy ];
    text = ''
      unit="waydroid-session"
      deadline=$((SECONDS + 120))
      started=0
      serial=

      fail() {
        notify-send --app-name="Guardian Tales" --icon=${lib.escapeShellArg icon} \
          "Guardian Tales" "$1" || true
        exit 1
      }

      # D3: disconnect adb, and stop the session only if it was started here.
      cleanup() {
        if [ -n "$serial" ]; then
          adb disconnect "$serial" >/dev/null 2>&1 || true
        fi
        if [ "$started" = 1 ]; then
          waydroid session stop >/dev/null 2>&1 || true
          systemctl --user stop "$unit" >/dev/null 2>&1 || true
        fi
      }
      trap cleanup EXIT

      expired() { [ "$SECONDS" -ge "$deadline" ]; }

      # Prerequisite first, so a broken host doesn't start a session (D2).
      # Android's uhid group is GID 3011.
      uhid_ok() {
        [ -d /sys/module/uhid ] && [ -c /dev/uhid ] || return 1
        local mode gid
        mode=$(stat -c %a /dev/uhid) && gid=$(stat -c %g /dev/uhid) || return 1
        mode=00$mode
        (( (''${mode: -1} & 6) == 6 )) && return 0
        [ "$gid" = 3011 ] && (( (''${mode: -2:1} & 6) == 6 ))
      }
      uhid_ok || fail "/dev/uhid is missing or not read-writable for Android's uhid group (3011). Load the uhid module and check its permissions."

      waydroid_status() { waydroid status 2>/dev/null || true; }

      # Captured first: with pipefail, grep -q closing the pipe early could
      # read as "not running" and start a second session.
      if ! grep -q '^Session:[[:space:]]*RUNNING' <<<"$(waydroid_status)"; then
        waydroid=$(command -v waydroid) || fail "waydroid not found on PATH."
        systemd-run --user --collect --quiet --unit="$unit" \
          --description="Waydroid session" "$waydroid" session start \
          || fail "Couldn't start the Waydroid session (systemd-run failed)."
        started=1
      fi

      ip=
      until [[ $ip =~ ^[0-9]+(\.[0-9]+){3}$ ]]; do
        expired && fail "Timed out waiting for the Waydroid session to get an IP address."
        sleep 1
        ip=$(waydroid_status | sed -n 's/^IP address:[[:space:]]*//p')
      done
      serial=$ip:5555

      until [ "$(timeout 10 adb -s "$serial" get-state 2>/dev/null || true)" = device ]; do
        expired && fail "Timed out connecting adb to $serial."
        timeout 10 adb connect "$serial" >/dev/null 2>&1 || true
        sleep 1
      done

      booted() {
        local prop
        prop=$(timeout 10 adb -s "$serial" shell getprop sys.boot_completed 2>/dev/null) || return 1
        [ "''${prop//$'\r'/}" = 1 ]
      }
      until booted; do
        expired && fail "Timed out waiting for Android to finish booting."
        sleep 1
      done

      # Android boots to its lock screen, and an app started behind it gets
      # paused and restarted. The lock screen has no credential, so it can be
      # dismissed (D2).
      unlocked() {
        local window
        window=$(timeout 10 adb -s "$serial" shell dumpsys window 2>/dev/null) || return 1
        [[ $window == *isKeyguardShowing=false* ]]
      }
      until unlocked; do
        expired && fail "Timed out dismissing Android's lock screen."
        timeout 10 adb -s "$serial" shell \
          'input keyevent KEYCODE_WAKEUP && wm dismiss-keyguard' >/dev/null 2>&1 || true
        sleep 1
      done

      # Waydroid shares the host kernel, so scrcpy's UHID pad (045e:028e)
      # shows up on the host too. SDL must not pick it up, or every pad
      # spawns another. Steam's virtual pad (28de:11ff) duplicates the
      # controller SDL already reads (design.md, Risks).
      export SDL_GAMECONTROLLER_IGNORE_DEVICES=0x045e/0x028e,0x28de/0x11ff

      # --stay-awake: if Android's display sleeps, Waydroid freezes the
      # container (suspend_action) and the window goes black.
      # --fullscreen: tiled, the window is smaller than the game (D5).
      rc=0
      scrcpy -s "$serial" --gamepad=uhid --no-audio --stay-awake --fullscreen \
        --start-app=${app} --window-title="Guardian Tales" || rc=$?
      [ "$rc" = 0 ] || fail "scrcpy exited with status $rc."
    '';
  };
in
{
  # Also on PATH for manual use.
  home.packages = [ pkgs.android-tools scrcpy ];

  # Waydroid rewrites its own "Guardian Tales" entry on every session start,
  # so this one has its own ID and name (D4). The icon is Waydroid's extract;
  # the entry still works if it's gone.
  xdg.desktopEntries.guardian-tales = {
    name = "Guardian Tales (scrcpy)";
    exec = lib.getExe guardian-tales;
    inherit icon;
    terminal = false;
    categories = [ "Game" ];
  };
}
