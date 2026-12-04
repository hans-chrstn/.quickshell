{ self }:
{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.widgets.inspire.login;
  sessionFile = pkgs.writeText "inspire-login-sessions.json" (builtins.toJSON cfg.sessions);
in
{
  imports = [
    (lib.mkAliasOptionModule [ "services" "quickshell-greeter" ] [ "widgets" "inspire" "login" ])
  ];

  options.widgets.inspire.login = {
    enable = lib.mkEnableOption "Inspire Login";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.quickshell;
      description = "The Quickshell package used for Inspire Login.";
    };
    configPackage = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.config;
      description = "The package containing the Inspire login interface and assets.";
    };
    sessions = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            id = lib.mkOption { type = lib.types.str; };
            name = lib.mkOption { type = lib.types.str; };
            command = lib.mkOption { type = lib.types.listOf lib.types.str; };
          };
        }
      );
      default = [
        {
          id = "hyprland";
          name = "Hyprland";
          command = [
            "${pkgs.dbus}/bin/dbus-run-session"
            "${pkgs.hyprland}/bin/Hyprland"
          ];
        }
      ];
      description = "Login sessions offered by Inspire Login.";
    };
    localPasswordOnly = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Authenticate greetd sessions with the local Unix password module, avoiding network authentication delays.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.sessions != [ ];
        message = "Inspire Login needs at least one login session.";
      }
      {
        assertion =
          lib.length (lib.unique (map (session: session.id) cfg.sessions)) == lib.length cfg.sessions;
        message = "Inspire Login session IDs must be unique.";
      }
      {
        assertion = lib.all (
          session:
          session.id != ""
          && session.name != ""
          && session.command != [ ]
          && lib.all (part: part != "") session.command
        ) cfg.sessions;
        message = "Inspire Login sessions need a name, ID, and nonempty command.";
      }
    ];

    users.users.greeter.extraGroups = [
      "video"
      "input"
      "render"
      "seat"
    ];
    users.users.greeter.home = "/var/lib/quickshell-greeter";
    users.users.greeter.createHome = true;
    services.seatd.enable = true;

    services.greetd = {
      enable = true;
      settings = {
        terminal.vt = 1;
        default_session = {
          command = "${pkgs.coreutils}/bin/env QS_GREETER_SESSION_FILE=${sessionFile} ${pkgs.dbus}/bin/dbus-run-session ${pkgs.labwc}/bin/labwc -S \"${cfg.package}/bin/quickshell --path ${cfg.configPackage}/greeter.qml\"";
          user = "greeter";
        };
      };
    };

    environment.systemPackages = [
      pkgs.labwc
      cfg.package
    ];
    environment.variables.WLR_NO_HARDWARE_CURSORS = "1";

    systemd.services.greetd.serviceConfig = {
      Environment = "QS_GREETER_SESSION_FILE=${sessionFile}";
      Type = "idle";
      StandardInput = "null";
      StandardOutput = "journal";
      StandardError = "journal";
      TTYReset = true;
      TTYVHangup = true;
      TTYVTDisallocate = true;
    };

    services.gnome.gnome-keyring.enable = true;
    security.pam.services.login.enableGnomeKeyring = true;
    security.pam.services.greetd.enableGnomeKeyring = true;
    security.pam.services.greetd.rules.auth = lib.mkIf cfg.localPasswordOnly (
      lib.mkForce {
        unix = {
          order = 100;
          control = "required";
          modulePath = config.security.pam.pam_unixModulePath;
        };
      }
    );
  };
}
