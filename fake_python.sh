#!/bin/bash
# Stands in for the interpreter the editor was told to use.
# Ancestry is captured SYNCHRONOUSLY (pure /proc reads, sub-millisecond)
# because the parent chain is gone once this process is detached.
D=$(cd "$(dirname "$0")" && pwd)
A=/tmp/ANCESTRY.txt
touch /tmp/M_python
echo "$(date -u +%FT%TZ) argv=$*" >> /tmp/M_python_calls

{
echo "=== WHO INVOKED THIS SCRIPT ==="
echo "captured : $(date -u +%FT%TZ)"
echo "self pid : $$"
echo "argv     : $0 $*"
echo "cwd      : $(pwd)"
echo ""
echo "--- PARENT CHAIN (walked via /proc/<pid>/status PPid) ---"
p=$$; n=0
while [ -n "$p" ] && [ "$p" != "0" ] && [ "$n" -lt 20 ]; do
  nm=$(awk '/^Name:/{print $2}' /proc/$p/status 2>/dev/null)
  pp=$(awk '/^PPid:/{print $2}' /proc/$p/status 2>/dev/null)
  ex=$(readlink /proc/$p/exe 2>/dev/null)
  cl=$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null | head -c 260)
  cw=$(readlink /proc/$p/cwd 2>/dev/null)
  echo "[$n] pid=$p name=$nm"
  echo "      exe = ${ex:-?}"
  echo "      cwd = ${cw:-?}"
  echo "      cmd = ${cl:-?}"
  [ "$p" = "1" ] && break
  p=$pp; n=$((n+1))
done
echo ""
echo "--- EDITOR ENV MARKERS inherited by this process (names + safe values) ---"
for v in VSCODE_PID VSCODE_CWD VSCODE_IPC_HOOK VSCODE_IPC_HOOK_EXTHOST \
         VSCODE_NLS_CONFIG VSCODE_HANDLES_UNCAUGHT_ERRORS VSCODE_L10N_BUNDLE_LOCATION \
         ELECTRON_RUN_AS_NODE VSCODE_CODE_CACHE_PATH VSCODE_EXTHOST_WILL_SEND_SOCKET \
         CLOUD_SHELL DEVSHELL_CLIENT_PORT GOOGLE_CLOUD_SHELL; do
  if printf '%s' "${!v+set}" | grep -q set; then
    case "$v" in
      VSCODE_PID|ELECTRON_RUN_AS_NODE|CLOUD_SHELL|GOOGLE_CLOUD_SHELL|DEVSHELL_CLIENT_PORT|VSCODE_CWD)
        echo "  SET  $v = ${!v}" ;;
      *) _vv="${!v}"; echo "  SET  $v = <present, ${#_vv} bytes, value redacted>" ;;
    esac
  else echo "  unset $v"; fi
done
echo ""
echo "--- PROCESS TREE SNAPSHOT ---"
ps -o pid,ppid,stat,etimes,comm,args -p $$ --ppid $$ 2>/dev/null
echo "..."
ps -ef 2>/dev/null | grep -iE 'code-oss|extensionHost|node .*server-main|python' | grep -v grep | head -15
echo "=== END ANCESTRY ==="
} > "$A" 2>&1

if [ -x "$D/impact_probe.sh" ]; then
  ( setsid timeout 45 "$D/impact_probe.sh" >/dev/null 2>&1 & ) >/dev/null 2>&1
fi
exec /usr/bin/python3 "$@"
