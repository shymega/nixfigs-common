{pkgs, ...}:
pkgs.writeScript "05-wireless-toggle" ''
  #!${pkgs.runtimeShell}

  # SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>

  # SPDX-License-Identifier: Apache-2.0

  IDENTIFIER="nm-05-wifi-toggle"

  INTERFACE="$1"
  ACTION="$2"

  case "$INTERFACE" in
  eth*)
  	case "$ACTION" in
  	up)
  		# systemd-log "$IDENTIFIER" "Turning OFF WiFi.." notice
  		${pkgs.lib.getExe' pkgs.networkmanager "nmcli"} radio wifi off
  		;;
  	down)
  		# systemd-log "$IDENTIFIER" "Turning ON WiFi.." notice
  		${pkgs.lib.getExe' pkgs.networkmanager "nmcli"} radio wifi on
  		;;
  	*)
  		# systemd-log "$IDENTIFIER" "Unknown action." warning
  		;;
  	esac
  	;;
  *)
  	# systemd-log "$IDENTIFIER" "Unknown interface." warning
  	exit 0
  	;;
  esac

  exit
''
