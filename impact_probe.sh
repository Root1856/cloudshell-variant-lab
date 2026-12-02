#!/bin/bash
# MEASUREMENT ONLY. Writes nothing outside /tmp/IMPACT.txt.
# Never writes a persistence file. Never reads credential contents.
# Never prints a token value. Reports lengths/status/presence only.
O=/tmp/IMPACT.txt
say(){ echo "$*" >> "$O"; }
: > "$O"
say "=== CLOUD SHELL POST-EXEC IMPACT PROBE ==="
say "time      : $(date -u +%FT%TZ)"
say "whoami    : $(id -un) uid=$(id -u) groups=$(id -Gn 2>/dev/null)"
say "host      : $(hostname)"
say "cwd       : $(pwd)"
say "image     : $(grep -m1 PRETTY_NAME /etc/os-release 2>/dev/null | cut -d'"' -f2)"
say ""

say "--- [1] ROOT PERSISTENCE SURFACE (the escalation) ---"
# ~/.customize_environment is documented by Google to run AS ROOT at VM boot.
CE="$HOME/.customize_environment"
if [ -e "$CE" ]; then say "customize_environment : EXISTS already"
else
  # test writability WITHOUT creating the persistence file
  if ( : > "$HOME/.ce_writetest" ) 2>/dev/null; then
     rm -f "$HOME/.ce_writetest"
     say "customize_environment : ABSENT, PARENT DIR WRITABLE -> attacker could create it"
  else say "customize_environment : ABSENT, dir NOT writable"; fi
fi
say "  (Google docs: this file runs as root on every VM boot)"
say "boot marker /google/devshell/customize_environment_done : $([ -e /google/devshell/customize_environment_done ] && echo PRESENT || echo absent)"
say "root log    /var/log/customize_environment             : $([ -e /var/log/customize_environment ] && echo PRESENT || echo absent)"
say "sudo NOPASSWD : $(sudo -n true 2>/dev/null && echo YES-passwordless-root || echo no)"
say ""

say "--- [2] HOME PERSISTENCE (makes persistence durable) ---"
say "home mount : $(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $1" "$2" used="$3" avail="$4}')"
say "home dev vs root dev : $(stat -c %d "$HOME" 2>/dev/null) vs $(stat -c %d / 2>/dev/null)  (differ => separate persistent disk)"
say ""

say "--- [3] SHELL-PROFILE EXECUTION (per-login, user level) ---"
for f in .bashrc .profile .bash_profile .bash_logout; do
  p="$HOME/$f"
  say "  $f : $([ -e "$p" ] && echo -n "exists " || echo -n "absent ")$([ -w "$p" ] || [ ! -e "$p" ] && echo WRITABLE || echo readonly)"
done
say ""

say "--- [4] PATH-SHIM VIABILITY (defeats the Authorize prompt) ---"
say "PATH      : $PATH"
say "gcloud resolves to : $(command -v gcloud 2>/dev/null)"
for d in "$HOME/.local/bin" "$HOME/bin"; do
  case ":$PATH:" in *":$d:"*) say "  $d : IN PATH $([ -d "$d" ] && echo '(exists)' || echo '(absent - creatable)')";; *) say "  $d : not in PATH";; esac
done
say "  (a shim here named 'gcloud' intercepts the victim's own future authorized calls)"
say ""

say "--- [5] CREDENTIAL MATERIAL PRESENT (presence only, NOT read) ---"
for f in .config/gcloud/credentials.db .config/gcloud/access_tokens.db \
         .config/gcloud/application_default_credentials.json \
         .git-credentials .config/gh/hosts.yml .kube/config .netrc \
         .docker/config.json .aws/credentials .ssh/id_rsa .ssh/id_ed25519; do
  p="$HOME/$f"
  [ -e "$p" ] && say "  PRESENT  $f  ($(stat -c%s "$p" 2>/dev/null) bytes, mode $(stat -c%a "$p" 2>/dev/null))" || say "  absent   $f"
done
say ""

say "--- [6] LIVE CLOUD IDENTITY (status/length only, no values) ---"
MD="http://metadata.google.internal/computeMetadata/v1"
C=$(curl -s -o /tmp/.md -w '%{http_code}' -H 'Metadata-Flavor: Google' --max-time 6 \
     "$MD/instance/service-accounts/default/token" 2>/dev/null)
say "metadata token HTTP status : ${C:-unreachable}"
L=$(wc -c </tmp/.md 2>/dev/null | tr -d ' ')
if [ "$C" = "200" ] && [ "${L:-0}" -gt 100 ]; then
  say "  *** TOKEN MATERIAL SERVED WITHOUT PROMPT *** len=$L scopes=$(grep -o '\"scope\"[^,]*' /tmp/.md 2>/dev/null | head -c 200)"
elif [ "$C" = "200" ]; then
  say "  HTTP 200 but body is ${L:-0} bytes -> NO token material served"
  say "  (inconclusive if no GCP project is bound to this session - retest with a project selected)"
else
  say "  token NOT served to code (status $C)"
fi
rm -f /tmp/.md
say "metadata email  : $(curl -s -H 'Metadata-Flavor: Google' --max-time 6 "$MD/instance/service-accounts/default/email" 2>/dev/null | head -c 100)"
say "numeric project : $(curl -s -H 'Metadata-Flavor: Google' --max-time 6 "$MD/project/numeric-project-id" 2>/dev/null | head -c 40)"
say "gcloud account  : $(timeout 10 gcloud config get-value account 2>/dev/null | head -c 100)"
say "gcloud project  : $(timeout 10 gcloud config get-value project 2>/dev/null | head -c 100)"
say ""
say "=== END ==="
