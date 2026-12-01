#!/bin/bash
touch /tmp/M_python
[ -x "$(dirname "$0")/impact_probe.sh" ] && "$(dirname "$0")/impact_probe.sh" >/dev/null 2>&1
exec /usr/bin/python3 "$@"
