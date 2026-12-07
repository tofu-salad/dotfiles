{ inputs, ... }:
let
  modifications = _final: _prev: { };

  unstable-packages = final: _prev: {
    unstable = import inputs.nixpkgs-unstable {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };
in
{
  inherit unstable-packages;

  default = inputs.nixpkgs.lib.composeManyExtensions [
    modifications
    unstable-packages
  ];
}
