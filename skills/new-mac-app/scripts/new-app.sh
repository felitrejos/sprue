#!/bin/zsh
# Starts a menu bar app from the template in assets.
#
#     new-app.sh <Name> <bundle id> <folder>
#
# The name is one word, as it goes into Swift and file names. SPRUE_VERSION picks the release of
# Sprue to build on, the newest one by default.
set -euo pipefail

[[ $# == 3 ]] || { sed -n '2,7s/^# \{0,1\}//p' "$0" >&2; exit 64; }
name=$1 bundle=$2 folder=$3
[[ $name =~ '^[A-Z][A-Za-z0-9]*$' ]] || { echo "\"$name\" has to be one word that starts with a capital letter" >&2; exit 64; }
[[ $bundle =~ '^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$' ]] || { echo "\"$bundle\" isn't a bundle id, such as com.example.app" >&2; exit 64; }
[[ ! -e $folder/project.yml ]] || { echo "$folder already has a project.yml" >&2; exit 73; }

version=${SPRUE_VERSION:-$(git ls-remote --tags --refs --sort=-v:refname https://github.com/felitrejos/sprue | head -n 1 | sed 's#.*/##')}
[[ -n $version ]] || { echo "Couldn't read Sprue's releases" >&2; exit 69; }

mkdir -p "$folder"
cp -R "${0:A:h}/../assets/menu-bar-app/." "$folder"
find "$folder" -type f -not -path '*/.git/*' -exec \
    sed -i '' -e "s/__APP__/$name/g" -e "s/__BUNDLE__/$bundle/g" -e "s/__SPRUE__/$version/g" {} +
echo "Started $name in $folder, on Sprue $version"
