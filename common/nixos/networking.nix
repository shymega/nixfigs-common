# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{
  config,
  pkgs,
  inputs,
  ...
}: let
  inherit (pkgs.lib) optionals hasSuffix;
in {
  networking.networkmanager = {
    dns = "systemd-resolved";
    unmanaged = [
      "iphone0"
      "android0"
    ];
    ensureProfiles.profiles =
      inputs.nixfigs-networks.networks.all
      // inputs.nixfigs-networks.networks.work;
    wifi.macAddress = "stable-ssid";
    wifi.scanRandMacAddress = true;
    ethernet.macAddress = "stable";
    wifi.powersave = true;
    enable = true;
    dispatcherScripts = optionals (hasSuffix "-LINUX" config.networking.hostName) [
      {
        source = import ./networkmanager/dispatcher-scripts.d/05-wireless-toggle.nix {inherit pkgs;};
        type = "basic";
      }
    ];
  };

  networking.extraHosts = ''
    192.168.8.1 gl-inet.routers.rnet.rodriguez.org.uk
    100.70.185.78 mail.delta-zero.rodriguez.org.uk taskd.shymega.org.uk
  '';

  programs.nm-applet = {
    enable = true;
    indicator = true;
  };
}
