# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: Apache-2.0
#
{
  lib,
  pkgs,
  ...
}: {
  # NixOS only ships a `fusermount3` wrapper now, but FUSE 2 programs
  # (e.g. encfs) call /run/wrappers/bin/fusermount. fusermount3 speaks
  # the same protocol, so expose it under the old name too.
  security.wrappers.fusermount = {
    owner = "root";
    group = "root";
    setuid = true;
    source = "${lib.getBin pkgs.fuse3}/bin/fusermount3";
  };
}
