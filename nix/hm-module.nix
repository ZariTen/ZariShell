# Home Manager module: programs.zarishell
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.zarishell;
  zs = pkgs.callPackage ./packages.nix { };
  singleLine = lib.types.addCheck lib.types.str
    (value: value != "" && builtins.match "[^[:cntrl:]]*" value != null);
  defaultIconTheme =
    if lib.attrByPath [ "gtk" "enable" ] false config then
      let name = lib.attrByPath [ "gtk" "iconTheme" "name" ] null config;
      in if builtins.isString name && name != "" then name else null
    else
      null;
  shellPackage =
    if cfg.iconTheme == null then
      cfg.package
    else
      pkgs.runCommandLocal "zarishell-shell" { } ''
        cp -rL ${cfg.package} $out
        chmod u+w "$out" "$out/shell.qml"
        {
          printf '//@ pragma IconTheme %s\n' ${lib.escapeShellArg cfg.iconTheme}
          cat "$out/shell.qml"
        } > "$out/shell.qml.tmp"
        mv "$out/shell.qml.tmp" "$out/shell.qml"
      '';
in
{
  options.programs.zarishell = {
    enable = lib.mkEnableOption "ZariShell, a themeable Quickshell desktop shell";

    package = lib.mkOption {
      type = lib.types.package;
      default = zs.shell;
      description = "Quickshell config directory for the shell.";
    };

    configName = lib.mkOption {
      type = lib.types.str;
      default = "shell";
      description = "Quickshell config name (`quickshell -c <name>`; used by IPC keybinds).";
    };

    pamService = lib.mkOption {
      type = lib.types.strMatching "[A-Za-z0-9][A-Za-z0-9_.-]*";
      default = "hyprlock";
      description = "PAM service used to unlock the session. Provision it with the ZariShell NixOS PAM module or a system-managed PAM policy; Home Manager cannot create /etc/pam.d entries.";
    };

    systemdTarget = lib.mkOption {
      type = lib.types.str;
      default = "hyprland-session.target";
      description = "systemd user target that starts the shell.";
    };

    wallpaperDir = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/Pictures/Wallpapers";
      description = "Folder listed by the wallpaper picker.";
    };

    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/home/me/Pictures/Wallpapers/space.png";
      description = "Default wallpaper path until one is picked (null = none).";
    };

    iconTheme = lib.mkOption {
      type = lib.types.nullOr singleLine;
      default = defaultIconTheme;
      defaultText = lib.literalExpression "if config.gtk.enable then config.gtk.iconTheme.name else null";
      example = "Papirus-Dark";
      description = "XDG icon theme baked into shell.qml via `//@ pragma IconTheme`. When set, the service clears QT_QPA_PLATFORMTHEME so Qt skips loading GTK3/Pango/Cairo while keeping themed app icons. Set to null to keep the session's Qt platform theme.";
    };

    renderLoop = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum [ "basic" "threaded" ]);
      default = null;
      example = "basic";
      description = "Optional Qt Quick scene-graph render loop (`QSG_RENDER_LOOP`). Setting \"basic\" shares one GL context across windows (lower RAM/GPU memory on single-monitor or matched-refresh setups); null keeps Qt's default threaded loop for mixed-refresh multi-monitor setups.";
    };

    screenshot.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the `screenshot-region` helper.";
    };

    runtimePackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = with pkgs; [ bash brightnessctl cliphist wl-clipboard coreutils pciutils getent libqalculate util-linux curl jq libjpeg_turbo hyprpicker ];
      description = "Programs the shell's Process {} calls need on the service PATH (pciutils names GPUs, hyprpicker powers the accent color picker, and util-linux plus jq find extra disks for the system monitor).";
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = with pkgs; [ brightnessctl cliphist libnotify grim slurp hyprpicker ];
      description = "Extra packages installed into home.packages alongside the shell.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.optional cfg.screenshot.enable zs.screenshot-region ++ cfg.extraPackages;

    programs.quickshell = {
      enable = true;
      systemd = {
        enable = true;
        target = cfg.systemdTarget;
      };
      activeConfig = cfg.configName;
      configs.${cfg.configName} = shellPackage;
    };

    systemd.user.services.quickshell = {
      # Restart on `home-manager switch` so QML edits take effect; otherwise the
      # running instance keeps the old store path.
      Unit.X-Restart-Triggers = [ "${shellPackage}" ];
      # User services don't get the login PATH; Process {} calls need these.
      Service.Environment = [
        "PATH=${lib.makeBinPath cfg.runtimePackages}:%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin"
        "ZARISHELL_WALLPAPER_DIR=${cfg.wallpaperDir}"
        "ZARISHELL_PAM_SERVICE=${cfg.pamService}"
        # Cap jemalloc arenas and decay dirty pages quickly so Qt/EGL thread
        # pools do not hoard hundreds of MB of private heap over long sessions.
        "MALLOC_CONF=narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:1000"
        # Silence noisy Quickshell D-Bus property warnings (e.g. Flatpak
        # Electron tray icons failing IconName and Firefox MPRIS teardown races)
        # and Qt's duplicate host-portal registration warning at startup.
        "QT_LOGGING_RULES=quickshell.dbus.properties.warning=false;qt.qpa.services.warning=false"
      ]
      ++ lib.optional (cfg.wallpaper != null) "ZARISHELL_WALLPAPER=${cfg.wallpaper}"
      ++ lib.optional (cfg.iconTheme != null) "QT_QPA_PLATFORMTHEME="
      ++ lib.optional (cfg.renderLoop != null) "QSG_RENDER_LOOP=${cfg.renderLoop}";
    };
  };
}
