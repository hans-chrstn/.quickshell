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
  ];
}
