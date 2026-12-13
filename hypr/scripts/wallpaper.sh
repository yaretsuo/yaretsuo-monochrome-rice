#!/usr/bin/env bash

data_home=${XDG_DATA_HOME:-}
[[ $data_home == /* ]] || data_home=$HOME/.local/share
bundled=$data_home/yaretsuo-monochrome-rice/wallpapers
pictures=$HOME/Pictures

declare -a images=() rows=()
for directory in "$pictures" "$bundled"; do
    [[ -d $directory ]] || continue
    while IFS= read -r -d '' image; do
        filename=${image##*/}
        if [[ $directory == "$bundled" && -f $pictures/$filename && ! -L $pictures/$filename ]]; then
            continue
        fi
        images+=("$image")
        rows+=("${filename//[$'\r\n\x1f']/ }")
    done < <(find "$directory" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print0 | sort -z)
done
(( ${#images[@]} )) || exit 0

selected=$(
    for index in "${!images[@]}"; do
        image=${images[index]}
        printf '%s' "${rows[index]}"
        if [[ $image != *[$'\r\n\x1f']* ]]; then
            printf '\0icon\x1f%s' "$image"
        fi
        printf '\n'
    done | rofi -dmenu -no-custom -format i -p ' '
) || exit 0

if [[ $selected =~ ^[0-9]+$ && -v 'images[selected]' ]]; then
    awww img "${images[selected]}" \
        --transition-type fade \
        --transition-duration 1.5 \
        --transition-fps 60 \
        --transition-bezier 0.16,1,0.3,1
fi
