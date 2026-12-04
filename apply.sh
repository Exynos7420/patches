#!/usr/bin/env bash
# Exynos 7420 patches for LineageOS 20.0
#
# Usage: apply.sh [apply|revert|status] [--no-cellular]
#
# Run it from the root of the LineageOS tree, or set ANDROID_ROOT.
# The patches are applied to the working trees with "git apply" and are not
# committed, so "revert" puts every repository back exactly as it was.
# Nothing is changed unless every patch can be applied (or reverted) cleanly.
#
#   --no-cellular   also handle the optional patches in no-cellular/ that build
#                   the ROM without modem/RIL support (Wi-Fi only devices or
#                   devices used without a SIM).
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${ANDROID_ROOT:-$PWD}"

# repository : patch (relative to this directory), applied in this order
REQUIRED=(
  "system/security:system_security/0001-keystore-hackup.patch"
  "frameworks/base:frameworks_base/0001-Revert-fp-always-on-changes.patch"
  "frameworks/base:frameworks_base/0002-hwui-reset-to-android-13.0.0_r13.patch"
)
NO_CELLULAR=(
  "device/samsung/universal7420-common:no-cellular/device-common.patch"
  "vendor/samsung:no-cellular/vendor.patch"
  "kernel/samsung/universal7420:no-cellular/kernel.patch"
)

cmd=status
pairs=("${REQUIRED[@]}")
for arg in "$@"; do
  case $arg in
    apply|revert|status) cmd=$arg ;;
    --no-cellular) pairs+=("${NO_CELLULAR[@]}") ;;
    *) echo "usage: $0 [apply|revert|status] [--no-cellular]"; exit 2 ;;
  esac
done

[ -d "$ROOT/frameworks/base" ] || { echo "$ROOT is not an Android source tree (run from its root or set ANDROID_ROOT)"; exit 1; }

state() {  # prints applied | clean | conflict
  if git -C "$ROOT/$1" apply -R --check "$DIR/$2" 2>/dev/null; then echo applied
  elif git -C "$ROOT/$1" apply --check "$DIR/$2" 2>/dev/null; then echo clean
  else echo conflict; fi
}

case $cmd in
  status)
    for p in "${pairs[@]}"; do printf '%-10s %s\n' "$(state "${p%%:*}" "${p#*:}")" "${p#*:}"; done ;;
  apply)
    # Patches for the same repository depend on each other, so apply in order
    # and undo everything done so far if one of them fails.
    done_list=()
    for p in "${pairs[@]}"; do
      repo=${p%%:*}; patch=${p#*:}
      if git -C "$ROOT/$repo" apply -R --check "$DIR/$patch" 2>/dev/null; then echo "skip   $patch (already applied)"; continue; fi
      if git -C "$ROOT/$repo" apply "$DIR/$patch" 2>/dev/null; then echo "apply  $patch"; done_list=("$p" "${done_list[@]}")
      else
        echo "FAILED $patch does not apply to $repo; undoing"
        for d in "${done_list[@]}"; do git -C "$ROOT/${d%%:*}" apply -R "$DIR/${d#*:}"; done
        exit 1
      fi
    done ;;
  revert)
    for ((i=${#pairs[@]}-1; i>=0; i--)); do
      p=${pairs[i]}; repo=${p%%:*}; patch=${p#*:}
      if git -C "$ROOT/$repo" apply -R "$DIR/$patch" 2>/dev/null; then echo "revert $patch"
      else echo "skip   $patch (not applied)"; fi
    done ;;
esac
