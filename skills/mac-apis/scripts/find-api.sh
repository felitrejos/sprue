#!/bin/zsh
# Finds a declaration in the installed macOS SDK, with the lines above it that say which macOS it
# needs. This is what the compiler reads, so it settles whether an API exists.
#
#     find-api.sh glassEffect                      # in SwiftUI, AppKit, Foundation and Swift itself
#     find-api.sh SMAppService ServiceManagement   # in the frameworks named
#
# C and Objective-C frameworks go by their own names: "setFrame", not "setFrame(_:display:)", and
# "CGEventSourceSecondsSinceLastEventType", not "secondsSinceLastEventType". A miss lists close names.
set -euo pipefail

[[ $# -ge 1 ]] || { sed -n '2,9s/^# \{0,1\}//p' "$0" >&2; exit 64; }
name=$1
shift
sdk=$(xcrun --sdk macosx --show-sdk-path)
frameworks=($@)
(( $#frameworks )) || frameworks=(SwiftUI SwiftUICore AppKit Foundation)
places=($sdk/System/Library/Frameworks/${^frameworks}.framework(N))
(( $#places == $#frameworks )) || { echo "Not every framework of $frameworks is in $sdk" >&2; exit 66; }
[[ $# -gt 0 ]] || places+=($sdk/usr/lib/swift)

found=$(find -L $places -path '*/Versions/Current' -prune -o -path '*/Versions/A' -prune -o \
    \( -name '*.h' -o -name 'arm64e-apple-macos.swiftinterface' \) -print0 |
    xargs -0 awk -v name="$name" '
        FNR == 1 { above = around = "" }
        /^[ \t]*(\*|\/\/|\/\*)/ { next }
        {
            swift = FILENAME ~ /swiftinterface$/
            hit = swift ? $0 ~ "(func|var|let|struct|class|enum|protocol|actor|case|typealias) " name "([^A-Za-z0-9_]|$)" \
                : $0 ~ "(^[-+] ?\\([^)]*\\) ?|@(interface|protocol) |@property.*[ *]|_ENUM\\([^,]*, ?|_OPTIONS\\([^,]*, ?|^(extern|[A-Z_]*EXTERN|[A-Z_]*EXPORT).*[ *]|^ *)" name "([^A-Za-z0-9_]|$)"
        }
        hit && !seen[$0]++ {
            file = FILENAME
            sub(".*/Frameworks/", "", file); sub(".*/usr/lib/", "", file)
            print "// " file ":" FNR
            printf "%s%s%s\n\n", /^ / ? around : "", above, substr($0, 1, 400)
        }
        # What a Swift extension says about availability holds for all it contains.
        /^[^ @#}]/ && /{$/ { around = above }
        /macOS|anyAppleOS|AVAILABLE/ && (/^ *@.*available/ || /^API_/) { above = above substr($0, 1, 300) "\n"; next }
        !/^ *[@#]/ { above = "" }')
if [[ -z $found ]]; then
    echo "$name isn't declared in $frameworks of ${sdk:t}" >&2
    close=$(grep -rhoiE "[A-Za-z_]*${name}[A-Za-z_]*" --include='*.h' --include='arm64e-apple-macos.swiftinterface' $places | sort -u | head -n 8) || true
    [[ -z $close ]] || echo "Close to it: ${close//$'\n'/, }" >&2
    exit 1
fi
print -r -- $found
