#!/bin/bash
# Stand-in for powerline/fonts' install.sh: like upstream, it copies into the
# font dir without creating it.
case "$(uname -s)" in Darwin) dir="$HOME/Library/Fonts" ;; *) dir="$HOME/.local/share/fonts" ;; esac
cp "$(dirname "$0")/Fake Powerline.ttf" "$dir/"
