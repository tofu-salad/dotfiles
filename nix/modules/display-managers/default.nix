{
  lib,
  ...
}:
with lib;
{
  imports = [
    ./greetd.nix
  ];

  options.display.manager = mkOption {
    type = types.nullOr (
      types.enum [
        "greetd"
      ]
    );
    default = null;
    description = "Standalone display manager to use";
  };
}
