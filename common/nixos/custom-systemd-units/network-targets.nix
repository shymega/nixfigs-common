# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{pkgs, ...}: let
  inherit (pkgs.lib) getExe';
  inherit (pkgs) writeShellScript;
in {
  systemd = {
    services = {
      network-online = {
        unitConfig = {
          PartOf = ["network-online.target"];
          Description = "Network is Online";
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = "true";
          ExecStart = "-${getExe' pkgs.coreutils "touch"} /tmp/network-online.flag";
          ExecStop = "-${getExe' pkgs.coreutils "rm"} /tmp/network-online.flag";
        };
        wantedBy = ["network-online.target"];
      };
      network-mifi = {
        unitConfig = {
          Description = "Network condition helper for MiFi connections";
          PartOf = ["network-mifi.target"];
        };
        path = [pkgs.nm-scripts];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = "true";
          ExecCondition = writeShellScript "network-mifi-condition" ''
            [[ "$(net-name)" == dzr_* ]]
          '';
          ExecStart = "-${getExe' pkgs.coreutils "touch"} /tmp/network-mifi.flag";
          ExecStop = "-${getExe' pkgs.coreutils "rm"} /tmp/network-mifi.flag";
        };
        wantedBy = ["network-mifi.target"];
      };
      network-portal = {
        unitConfig = {
          Description = "Network condition helper for captive portals";
          PartOf = ["network-portal.target"];
        };
        path = with pkgs; [curl iproute2 jq nm-scripts shymega-scripts];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = "true";
          ExecCondition = writeShellScript "network-portal-condition" ''
            net-name && net-is-portal
          '';
          ExecStart = "-${getExe' pkgs.coreutils "touch"} /tmp/network-portal.flag";
          ExecStop = "-${getExe' pkgs.coreutils "rm"} /tmp/network-portal.flag";
        };
        wantedBy = ["network-portal.target"];
      };
      network-rnet = {
        unitConfig = {
          Description = "Network condition helper for family network";
          PartOf = ["network-rnet.target"];
        };
        path = with pkgs; [iputils nm-scripts shymega-scripts];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = "true";
          ExecCondition = writeShellScript "network-rnet-condition" ''
            case "$(net-name)" in
            RNET) exit 0 ;;
            ethernet.online) [[ "$(net-is-rnet)" == "RNET" ]] ;;
            *) exit 1 ;;
            esac
          '';
          ExecStart = "-${getExe' pkgs.coreutils "touch"} /tmp/network-rnet.flag";
          ExecStop = "-${getExe' pkgs.coreutils "rm"} /tmp/network-rnet.flag";
        };
        wantedBy = ["network-rnet.target"];
      };
      network-vpn = {
        unitConfig = {
          Description = "Network condition helper for VPN connections";
          PartOf = ["network-vpn.target"];
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = "true";
          ExecStart = "-${getExe' pkgs.coreutils "touch"} /tmp/network-vpn.flag";
          ExecStop = "-${getExe' pkgs.coreutils "rm"} /tmp/network-vpn.flag";
        };
        wantedBy = ["network-vpn.target"];
      };
    };

    # BindsTo, as a target with Requires still starts when ExecCondition fails.
    targets = {
      network-mifi = {
        unitConfig = {
          Description = "Connected to MiFi";
          BindsTo = ["network-mifi.service"];
          After = ["network-mifi.service"];
        };
      };

      network-portal = {
        unitConfig = {
          Description = "Connected to captive portal";
          BindsTo = ["network-portal.service"];
          After = ["network-portal.service"];
        };
      };

      network-rnet = {
        unitConfig = {
          Description = "Connected to family network";
          BindsTo = ["network-rnet.service"];
          After = ["network-rnet.service"];
        };
      };
      network-vpn = {
        unitConfig = {
          Description = "Connected to a VPN";
          Requires = ["network-vpn.service"];
        };
      };
    };
  };
}
