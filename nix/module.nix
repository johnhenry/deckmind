{ config, lib, pkgs, ... }:

let
  cfg = config.programs.deckmind;
in
{
  options.programs.deckmind = {
    enable = lib.mkEnableOption "DeckMind, with a login session of its own";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./package.nix { };
      defaultText = lib.literalMD "built from this repository";
      description = "The DeckMind package.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    # Adds "DeckMind" to the sessions of the login screen; it is not made the default.
    services.displayManager.sessionPackages = [ cfg.package ];
    programs.gamescope.enable = true;

    # Lets the user at the machine read the Steam Deck's controller (/dev/hidraw*).
    hardware.steam-hardware.enable = lib.mkDefault true;
  };
}
