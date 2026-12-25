#!/bin/zsh
# Renders an object file with Blender, with no window and no network. One render at a time.
#
#     BLENDER=/Applications/Blender.app render.sh object.py light|dark out.png [pixels] [samples]
#
# Draft at 512 px and 48 samples, and finish at 1024 px and 512 samples.
here=${0:A:h}
[[ $# -ge 3 ]] || { sed -n '2,6s/^# \{0,1\}//p' "$0" >&2; exit 64; }
export BLENDER_USER_RESOURCES=${TMPDIR:-/tmp}/sprue-blender
mkdir -p "$BLENDER_USER_RESOURCES"
log=$BLENDER_USER_RESOURCES/render.log
lockf -k "$BLENDER_USER_RESOURCES/lock" "${BLENDER:-/Applications/Blender.app}/Contents/MacOS/Blender" \
    --background --factory-startup --offline-mode --python-exit-code 1 \
    --python "$here/studio.py" -- "${1:A}" "$2" "${3:A}" "${@:4}" > "$log" 2>&1 ||
    { grep -E "Error|line [0-9]" "$log" | tail -8 >&2; echo "The whole log is in $log" >&2; exit 1; }
