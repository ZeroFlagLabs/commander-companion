#!/bin/sh
# Local per-user supervisor; no administrator rights or exported account data.
set -eu
umask 077
root=$1
export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
# Do not compete with an already running official node agent.
if /bin/ps -xww -U "$(/usr/bin/id -un)" -o command= | /usr/bin/grep -Eq '^(.*\/)?node +[^ ]+/(desktop-commander|desktop-commander-mcp/(dist/)?index\.js) +remote *$'; then
  echo "An external Desktop Commander agent is already running."
  exit 0
fi
cd "$root"
rm -f terminal.input
mkfifo -m 600 terminal.input
if [ -f terminal.log ]; then mv -f terminal.log terminal.previous.log; fi
: > terminal.log
chmod 600 terminal.log
if command -v npx >/dev/null 2>&1 && node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 22 ? 0 : 1)' >/dev/null 2>&1; then
  exec "$root/agent-pty" "$root" "$(command -v npx)" --yes @wonderwhy-er/desktop-commander@latest remote
else
  exec "$root/agent-pty" "$root" /bin/sh -c '/usr/bin/curl -fsSL https://raw.githubusercontent.com/wonderwhy-er/DesktopCommanderMCP/main/scripts/remote/remote-macos.sh | /bin/sh'
fi
