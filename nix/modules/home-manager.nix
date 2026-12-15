{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.widgets.inspire;
  system = pkgs.stdenv.hostPlatform.system;
in
{
  options.widgets.inspire = {
    enable = lib.mkEnableOption "Inspire desktop shell";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${system}.quickshell;
      description = "The Quickshell package used for Inspire.";
    };
    configPackage = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${system}.config;
      description = "The packaged Inspire shell configuration.";
    };
    systemd.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Start the Inspire shell with the Home Manager Quickshell service.";
    };
    easyeffects = {
      enable = lib.mkEnableOption "the Inspire EasyEffects controls";
      package = lib.mkOption {
        type = lib.types.package;
        default = self.packages.${system}.easyeffects-control;
        description = "The EasyEffects package used by the Home Manager service.";
      };
    };
    filechooser = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = cfg.enable;
        description = "Use the Inspire FileChooser portal for desktop file dialogs.";
      };
      package = lib.mkOption {
        type = lib.types.package;
        default = self.packages.${system}.filechooser-portal;
        description = "The Inspire FileChooser portal backend package.";
      };
    };
    screenpicker = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = cfg.enable;
        description = "Use the Inspire chooser for Hyprland screen sharing.";
      };
      package = lib.mkOption {
        type = lib.types.package;
        default = self.packages.${system}.screen-picker;
        description = "The Inspire screen sharing chooser package.";
      };
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      programs.quickshell = {
        enable = true;
        package = cfg.package;
        configs.inspire = cfg.configPackage;
        activeConfig = "inspire";
        systemd.enable = cfg.systemd.enable;
      };
    })
    (lib.mkIf cfg.easyeffects.enable {
      services.easyeffects = {
        enable = true;
        package = cfg.easyeffects.package;
      };
    })
    (lib.mkIf cfg.filechooser.enable {
      home.packages = [ cfg.filechooser.package ];
      xdg.portal = {
        enable = true;
        extraPortals = [ cfg.filechooser.package ];
        config = {
          common."org.freedesktop.impl.portal.FileChooser" = [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.FileChooser.OpenFile" = lib.mkForce [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.FileChooser.SaveFile" = lib.mkForce [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.FileChooser.SaveFiles" = lib.mkForce [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.AppChooser" = [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.Access" = [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.Wallpaper" = [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.Account" = [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.DynamicLauncher" = [
            "inspire"
            "gtk"
          ];
          common."org.freedesktop.impl.portal.Print" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.FileChooser" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.FileChooser.OpenFile" = lib.mkForce [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.FileChooser.SaveFile" = lib.mkForce [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.FileChooser.SaveFiles" = lib.mkForce [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.AppChooser" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.Access" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.Wallpaper" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.Account" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.DynamicLauncher" = [
            "inspire"
            "gtk"
          ];
          hyprland."org.freedesktop.impl.portal.Print" = [
            "inspire"
            "gtk"
          ];
        };
      };
    })
    (lib.mkIf cfg.screenpicker.enable {
      home.packages = [ cfg.screenpicker.package ];
      xdg.configFile."hypr/xdph.conf".text = ''
        screencopy {
          custom_picker_binary = ${cfg.screenpicker.package}/bin/inspire-screen-picker
        }
      '';
    })
  ];
}
