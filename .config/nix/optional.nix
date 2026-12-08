# AI apps, desktop only: switch each on below and rebuild
{ lib, pkgs, isLaptop, ... }:

let
  unsloth = false;
  upscayl = false;
in
{
  config = lib.mkIf (!isLaptop) (lib.mkMerge [
    (lib.mkIf unsloth {
      environment.systemPackages = [ pkgs.unsloth-desktop ];
    })
    (lib.mkIf upscayl {
      environment.systemPackages = [ pkgs.upscayl ];
    })
  ]);
}
