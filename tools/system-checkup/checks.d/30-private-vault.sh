#!/bin/bash
#
# The Cryptomator vault "protected" is unlocked: its decrypted FUSE mount is in
# the mount table, answers a listing, and is not shared with other users.

# Checks run through system-checkup, which exports SYSTEM_CHECKUP_DIR.
: "${SYSTEM_CHECKUP_DIR:?run this check with: system-checkup --check <name>}"
# shellcheck source=tools/system-checkup/lib.sh
source "${SYSTEM_CHECKUP_DIR}/lib.sh"

# Cryptomator derives this path from its mount folder and the vault display
# name. Renaming the vault changes the path.
mountpoint="${HOME}/.local/share/Cryptomator/mnt/protected"

# Accept any type: Cryptomator sets no FUSE subtype, so the exact FSTYPE value
# is checked below by prefix only.
if ! check_mount_responds "${mountpoint}"; then
  printf 'Fix: unlock the vault "protected" in Cryptomator (tray icon)\n'
  exit 1
fi

fstype="$(findmnt -n -o FSTYPE --mountpoint "${mountpoint}")"
if [[ "${fstype}" != fuse* ]]; then
  printf '%s is mounted as "%s", expected a FUSE mount\n' "${mountpoint}" "${fstype}"
  printf 'Fix: lock the vault in Cryptomator and select FUSE as its volume type\n'
  exit 1
fi

# Without allow_other, only the mounting user can open the decrypted files.
options="$(findmnt -n -o OPTIONS --mountpoint "${mountpoint}")"
if [[ ",${options}," == *,allow_other,* ]]; then
  printf '%s is mounted with allow_other; other users can open it\n' "${mountpoint}"
  printf 'Fix: remove allow_other from the custom mount flags of the vault in Cryptomator\n'
  exit 1
fi

printf 'Vault type is %s; other users have no access\n' "${fstype}"
