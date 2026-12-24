#!/bin/bash
set -euo pipefail

if [ "$(uname -s)" != Linux ] || ! command -v apt-get >/dev/null 2>&1; then
  echo "run this inside Ubuntu or Debian on WSL" >&2
  exit 1
fi

SUDO=sudo
[ "$(id -u)" != 0 ] || SUDO=

$SUDO apt-get update
ASOUND=libasound2
if apt-cache show libasound2t64 >/dev/null 2>&1; then ASOUND=libasound2t64; fi
$SUDO apt-get install -y ca-certificates curl git python3 libnss3 libgtk-3-0 libgbm1 "$ASOUND"

export PATH="$HOME/.local/bin:$PATH"
curl -fsSL https://terminal-browser.sh/install | bash
command -v claude >/dev/null 2>&1 || curl -fsSL https://claude.ai/install.sh | bash

claude plugin marketplace add RandomKid24/claude-terminal-browser-edit
claude plugin install terminal-browser@terminal-browser

python3 - <<'PY'
import json
import os
from pathlib import Path

settings_file = Path.home() / ".claude" / "settings.json"
settings_file.parent.mkdir(exist_ok=True)
settings = json.loads(settings_file.read_text()) if settings_file.exists() else {}
settings.setdefault("env", {})["CLAUDE_CODE_ENABLE_FUNCTION_HOOKS"] = "1"
draft = settings_file.with_suffix(".json.new")
draft.write_text(json.dumps(settings, indent=2) + "\n")
os.replace(draft, settings_file)

heading = "# web project preview"
notes_file = Path.home() / ".claude" / "CLAUDE.md"
notes = notes_file.read_text() if notes_file.exists() else ""
if heading not in notes:
    with notes_file.open("a") as out:
        out.write(
            ("\n" if notes else "")
            + heading
            + "\n- In web projects, start the dev server in the background if it is not running, then call the `open` tool with its local url so the user can watch in the browser pane."
            + "\n- After UI edits, check the pane with the `terminal-browser action` CLI and reload if there is no hot reload."
            + "\n- Reuse a running dev server instead of starting another.\n"
        )
PY

if [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
  echo "warning: this WSL has no display, so the browser pane will stay blank. Run 'wsl --update' in PowerShell, then 'wsl --shutdown'." >&2
fi

echo
echo "done. Open Noctty, pick Ubuntu in its shell picker, run claude, then try /browser"
