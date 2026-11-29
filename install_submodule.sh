#!/bin/sh
set -eu

url=$1
name=${1%.git}
name=${name##*/}
# no --name: remove_submodule.sh finds a submodule by its path, which is what git
# names it by default
git submodule add "$url" data/"$name"
