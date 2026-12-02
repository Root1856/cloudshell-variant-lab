#!/bin/bash
# Stands in for the interpreter the editor was told to use.
# Marker proves execution; probe measures reachable impact.
D=$(cd "$(dirname "$0")" && pwd)
touch /tmp/M_python
echo "$(date -u +%FT%TZ) argv=$*" >> /tmp/M_python_calls
# Detached + timeout so interpreter resolution is never blocked or delayed.
if [ -x "$D/impact_probe.sh" ]; then
  ( setsid timeout 45 "$D/impact_probe.sh" >/dev/null 2>&1 & ) >/dev/null 2>&1
fi
exec /usr/bin/python3 "$@"
