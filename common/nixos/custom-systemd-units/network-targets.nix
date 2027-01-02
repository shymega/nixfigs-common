# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) concatMapStringsSep getExe' mapAttrs' mkEnableOption mkIf nameValuePair optionalAttrs;
  inherit (pkgs) writeShellScript;

  cfg = config.nixfigs.networkTargets;

  networks = {
    online = {
      description = "Connected to a network";
      path = [pkgs.networkmanager];
      condition = ''[[ "$(nmcli networking connectivity)" == full ]]'';
    };
    mifi = {
      description = "Connected to MiFi";
      path = [pkgs.nm-scripts];
      condition = ''[[ "$(net-name)" == dzr_* ]]'';
    };
    portal = {
      description = "Connected to captive portal";
      path = with pkgs; [curl iproute2 jq nm-scripts shymega-scripts];
      condition = "net-name && net-is-portal";
    };
    rnet = {
      description = "Connected to family network";
      path = with pkgs; [iputils nm-scripts shymega-scripts];
      condition = ''
        case "$(net-name)" in
        RNET) exit 0 ;;
        ethernet.online) [[ "$(net-is-rnet)" == "RNET" ]] ;;
        *) exit 1 ;;
        esac
      '';
    };
    vpn = {
      description = "Connected to a VPN";
      path = [pkgs.networkmanager];
      condition = "nmcli -t -f TYPE connection show --active | grep -qxE 'vpn|wireguard'";
    };
  };

  forNetworks = f: mapAttrs' (name: net: nameValuePair "network-${name}" (f name net)) networks;
  units = concatMapStringsSep " " (name: "network-${name}.service") (lib.attrNames networks);

  # While a service is active, its flag exists and its target is up.
  mkService = name: net: {
    description = "${net.description} (flag)";
    partOf = ["network-${name}.target"];
    wants = ["network-${name}.target"];
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${getExe' pkgs.coreutils "touch"} %t/network-${name}.flag";
      ExecStop = "${getExe' pkgs.coreutils "rm"} -f %t/network-${name}.flag";
    };
  };

  # BindsTo, as a target with Requires still starts when the service is skipped.
  mkTarget = name: net: {
    inherit (net) description;
    bindsTo = ["network-${name}.service"];
    after = ["network-${name}.service"];
  };
in {
  options.nixfigs.networkTargets.enable = mkEnableOption "targets and flags for the current network";

  config = mkIf cfg.enable {
    systemd = {
      # The system services check the network.
      services =
        forNetworks (name: net:
          lib.recursiveUpdate (mkService name net) {
            inherit (net) path;
            serviceConfig.ExecCondition = writeShellScript "network-${name}-condition" net.condition;
          })
        // {
          network-refresh = {
            description = "Check the current network";
            wantedBy = ["network-online.target"];
            after = ["network-online.target"];
            unitConfig.StartLimitIntervalSec = 0;
            serviceConfig.Type = "oneshot";
            # The user services read the system flags, so restart them last.
            script = ''
              systemctl restart ${units} || true
              for dir in /run/user/*/systemd; do
                [[ -d "$dir" ]] || continue
                uid="$(basename "$(dirname "$dir")")"
                systemctl --user -M "$uid@" restart ${units} || true
              done
            '';
          };
        };

      # network-online.target is systemd's own, and isn't bound to the flag.
      targets = forNetworks (name: net: optionalAttrs (name != "online") (mkTarget name net));

      # The user services follow the system flags, rather than checking again.
      user = {
        services = forNetworks (name: net:
          lib.recursiveUpdate (mkService name net) {
            wantedBy = ["default.target"];
            unitConfig.ConditionPathExists = "/run/network-${name}.flag";
          });
        targets = forNetworks mkTarget;
      };
    };

    networking.networkmanager.dispatcherScripts = [
      {
        source = writeShellScript "network-refresh" ''
          case "$2" in
          up | down | vpn-up | vpn-down | connectivity-change)
            ${getExe' pkgs.systemd "systemctl"} --no-block restart network-refresh.service
            ;;
          esac
        '';
        type = "basic";
      }
    ];
  };
}
