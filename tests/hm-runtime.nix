# nix eval --offline --impure --json --expr 'import ./tests/hm-runtime.nix { homeManager = /path/to/home-manager; }'
{ homeManager }:
let
  flake = builtins.getFlake (toString ../.);
  pkgs = import flake.inputs.nixpkgs { system = builtins.currentSystem; };
  lib = pkgs.lib;
  evalHm = extra: (import (homeManager + "/modules") {
    inherit pkgs;
    configuration = {
      imports = [ flake.homeManagerModules.default extra ];
      home = { username = "rt-test"; homeDirectory = "/home/rt-test"; stateVersion = "26.05"; };
      programs.zarishell.enable = true;
    };
  }).config;

  plain = evalHm { };
  plainEnv = plain.systemd.user.services.quickshell.Service.Environment;

  withGtk = evalHm {
    gtk = {
      enable = true;
      iconTheme = {
        name = "TestIcons";
        package = pkgs.emptyDirectory;
      };
    };
  };
  withGtkEnv = withGtk.systemd.user.services.quickshell.Service.Environment;

  optedOut = evalHm {
    gtk = {
      enable = true;
      iconTheme = {
        name = "TestIcons";
        package = pkgs.emptyDirectory;
      };
    };
    programs.zarishell.iconTheme = null;
  };
  optedOutEnv = optedOut.systemd.user.services.quickshell.Service.Environment;

  basicLoop = evalHm {
    programs.zarishell.renderLoop = "basic";
  };
  basicLoopEnv = basicLoop.systemd.user.services.quickshell.Service.Environment;

  badIconTheme = builtins.tryEval (builtins.deepSeq
    (evalHm { programs.zarishell.iconTheme = "Bad\nTheme"; }).systemd.user.services.quickshell.Service.Environment
    true);
  emptyIconTheme = builtins.tryEval (builtins.deepSeq
    (evalHm { programs.zarishell.iconTheme = ""; }).systemd.user.services.quickshell.Service.Environment
    true);
in
assert lib.assertMsg (lib.elem "MALLOC_CONF=narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:1000" plainEnv)
  "Home Manager must configure jemalloc arena cap and fast decay by default";
assert lib.assertMsg (lib.elem "QT_LOGGING_RULES=quickshell.dbus.properties.warning=false;qt.qpa.services.warning=false" plainEnv)
  "Home Manager must silence noisy D-Bus property and portal warnings by default";
assert lib.assertMsg (!(lib.elem "QT_QPA_PLATFORMTHEME=" plainEnv))
  "Home Manager must keep QT_QPA_PLATFORMTHEME untouched when no iconTheme is known";
assert lib.assertMsg (!(lib.any (lib.hasPrefix "QSG_RENDER_LOOP=") plainEnv))
  "Home Manager must keep Qt's default render loop unless renderLoop is set";
assert lib.assertMsg (plain.programs.quickshell.configs.shell == plain.programs.zarishell.package)
  "Without iconTheme, Home Manager must reuse programs.zarishell.package directly";

assert lib.assertMsg (withGtk.programs.zarishell.iconTheme == "TestIcons")
  "iconTheme must default to config.gtk.iconTheme.name when gtk.enable is true";
assert lib.assertMsg (lib.elem "QT_QPA_PLATFORMTHEME=" withGtkEnv)
  "When iconTheme is set, Home Manager must clear QT_QPA_PLATFORMTHEME to skip GTK3";
assert lib.assertMsg (withGtk.programs.quickshell.configs.shell != withGtk.programs.zarishell.package)
  "When iconTheme is set, Home Manager must wrap shell.qml with //@ pragma IconTheme";
assert lib.assertMsg (withGtk.systemd.user.services.quickshell.Unit.X-Restart-Triggers == [ "${withGtk.programs.quickshell.configs.shell}" ])
  "X-Restart-Triggers must track the wrapped shell package";

assert lib.assertMsg (!(lib.elem "QT_QPA_PLATFORMTHEME=" optedOutEnv))
  "Setting iconTheme = null must opt out of clearing QT_QPA_PLATFORMTHEME even when gtk.enable is true";

assert lib.assertMsg (lib.elem "QSG_RENDER_LOOP=basic" basicLoopEnv)
  "Setting renderLoop = \"basic\" must export QSG_RENDER_LOOP=basic";

assert lib.assertMsg (!badIconTheme.success) "iconTheme must reject control characters";
assert lib.assertMsg (!emptyIconTheme.success) "iconTheme must reject empty strings";
"PASS Home Manager runtime optimization regression tests"
