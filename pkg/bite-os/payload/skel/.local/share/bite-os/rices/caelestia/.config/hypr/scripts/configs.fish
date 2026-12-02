#!/usr/bin/env fish

set -l _reload false

if ! test -d $argv
    mkdir -p $argv
end

if ! test -f $argv/hypr-vars.conf
    touch -a $argv/hypr-vars.conf
    set -l _reload true
end

if ! test -f $argv/hypr-user.conf
    touch -a $argv/hypr-user.conf
    set -l _reload true
end

if _reload
    hyprctl reload
end
