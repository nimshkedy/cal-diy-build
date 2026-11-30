#!/usr/bin/env bash
#
# Copy Cal.diy's CALENDSO_ENCRYPTION_KEY from the server into Infisical "Impact 11 Private"
# as CAL_DIY_CALENDSO_ENCRYPTION_KEY. Run by nimo, by hand:
#
#     bash /opt/impact11/products/cal-diy-build/tools/store_encryption_key.sh
#
# Why: Cal.diy encrypts connected-calendar tokens with this key. A database restore
# without it leaves every calendar connection unreadable (the n8n lesson of 2026-11-18).
#
# The key is never printed and never an argument: it travels ssh -> process substitution
# -> infisical. The check at the end compares SHA-256 hashes, not values.
set -euo pipefail

PROJ="16f99eb5-9666-4396-9bba-723fa8bd2092"
NAME="CAL_DIY_CALENDSO_ENCRYPTION_KEY"
HOST="root@138.197.8.123"

for tool in ssh infisical shasum; do
  command -v "$tool" >/dev/null 2>&1 || { echo "error: $tool not found" >&2; exit 1; }
done

# Remote side prints the raw value; quotes and the newline are stripped here, locally,
# so no nested shell quoting is needed.
read_key() {
  ssh -o BatchMode=yes "$HOST" 'sed -n "s/^CALENDSO_ENCRYPTION_KEY=//p" /opt/cal-diy/.env | head -1' \
    | tr -d "\"'\r\n"
}

echo "1/3 reading the key from the server..."
SERVER_HASH="$(read_key | shasum -a 256 | cut -d' ' -f1)"
EMPTY_HASH="$(printf '' | shasum -a 256 | cut -d' ' -f1)"
[ "$SERVER_HASH" != "$EMPTY_HASH" ] || { echo "error: no CALENDSO_ENCRYPTION_KEY in /opt/cal-diy/.env" >&2; exit 1; }

echo "2/3 writing $NAME to Infisical..."
infisical secrets set --projectId "$PROJ" --env=dev --file <(printf '%s=%s\n' "$NAME" "$(read_key)") >/dev/null 2>&1 \
  || { echo "error: infisical secrets set failed (is the CLI logged in?)" >&2; exit 1; }

echo "3/3 checking Infisical holds the same value..."
VAULT_HASH="$(infisical secrets get "$NAME" --projectId "$PROJ" --env=dev --plain 2>/dev/null | tr -d '\n' | shasum -a 256 | cut -d' ' -f1)"
if [ "$VAULT_HASH" = "$SERVER_HASH" ]; then
  echo "done: $NAME in Infisical matches the server."
else
  echo "error: the value in Infisical does not match the server's. Check $NAME by hand." >&2
  exit 1
fi
