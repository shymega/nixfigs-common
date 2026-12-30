# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{
  config,
  pkgs,
  lib,
  libx,
  ...
}: let
  cfg = config.nixfigs.fonts;
  inherit (libx) isLinux;
in
  with lib; {
    options = {
      nixfigs.fonts = {
        enable = mkOption {
          type = with types; bool;
          description = "Enables Nix-managed fonts.";
          default = true;
        };
        xdg.enable = mkOption {
          type = with types; bool;
          description = "Enables XDG font symlinking.";
          default = config.nixfigs.fonts.enable;
        };
        windows = {
          enable = mkOption {
            type = with types; bool;
            description = ''
              Enables the fonts from a Windows installation. These have to be
              added to the Nix store by hand first, or the build fails with
              instructions.
            '';
            default = false;
          };
          package = mkPackageOption pkgs "windows-fonts" {};
        };
      };
    };

    config = mkMerge [
      (mkIf cfg.enable {
        fonts.packages = with pkgs; [
          corefonts
          fira-code
          fira-code-symbols
          ibm-plex
          jetbrains-mono
          liberation_ttf
          noto-fonts
          noto-fonts-color-emoji
          source-code-pro
          terminus_font
          vista-fonts
        ];
      })
      (mkIf cfg.windows.enable {fonts.packages = [cfg.windows.package];})
      (mkIf (config.nixfigs.fonts.xdg.enable && isLinux) {fonts.fontDir.enable = true;})
    ];
  }
