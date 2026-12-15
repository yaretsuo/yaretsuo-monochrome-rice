# shellcheck shell=bash
# Shared deployment engine for install.sh and uninstall.sh.
PROJECT=yaretsuo-monochrome-rice
FORMAT=rice-manifest-1
GTK_THEME_NAME=Orchis-Monochrome
GTK_THEME_ID=data/themes/$GTK_THEME_NAME
declare -a FILES=() ACTIONS=() APPLIED=() CREATED_DIRS=()
declare -A SOURCE=() DEST=() INSTALLED=() BACKUP_SET=() BACKUP_SUM=()
declare -A BEFORE=() AFTER=() OWNED_BY_PACKAGE=()
DRY_RUN=0
CONFIGS_ONLY=0
SCOPE=user
TRANSACTION=
BACKUP_DIRECTORY=
STAGED=
COMMITTED=0

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

usage() {
    printf 'Usage: ./%s.sh [--dry-run] [--help]\n' "$1"
    printf '       sudo ./%s.sh --system [--dry-run]\n' "$1"
    if [[ $1 == install ]]; then
        printf '       ./install.sh --configs-only [--dry-run]\n'
        printf '       ./install.sh --packages PROFILE[,PROFILE...] [--dry-run]\n'
        printf 'Package profiles: all core desktop media audio sddm optional\n'
        printf 'Default: install the full package profile and deploy user configuration and assets.\n'
    else
        printf 'Default: remove unchanged user files recorded in the manifest and restore originals.\n'
    fi
    printf '%s\n' '--system manages only the SDDM theme and its project-specific drop-in.'
}

require_tools() {
    local tool
    for tool in "$@"; do
        command -v "$tool" >/dev/null || die "Required command unavailable: $tool"
    done
}

packages() {
    local selection=$1 profile package extra
    local -a profiles=() names=()
    local -A seen=()
    [[ $selection =~ ^[a-z]+(,[a-z]+)*$ ]] || die 'Expected a comma-separated list of package profiles.'
    IFS=, read -r -a profiles <<< "$selection"
    for profile in "${profiles[@]}"; do
        case $profile in
            all|core|desktop|media|audio|sddm|optional) ;;
            *) die "Unknown package profile: $profile" ;;
        esac
        while read -r package extra; do
            [[ -z $package || $package == \#* ]] && continue
            [[ $package =~ ^[a-z0-9][a-z0-9.+_-]*$ && -z $extra ]] || die "Invalid package entry: $profile"
            if [[ ! ${seen[$package]+yes} ]]; then
                names+=("$package")
                seen[$package]=1
            fi
        done < "$REPO_ROOT/packages/$profile"
    done
    (( ${#names[@]} > 0 )) || die 'No packages selected.'
    printf 'Packages: %s\n' "${names[*]}"
    (( DRY_RUN == 0 )) || return 0
    require_tools pacman sudo
    LC_ALL=C pacman -Si -- "${names[@]}" >/dev/null || die 'Package resolution failed in the local pacman sync database.'
    LC_ALL=C sudo pacman -S --needed -- "${names[@]}" || die 'Package installation failed.'
}

absolute_base() {
    local value=$1 fallback=$2
    [[ $value == /* ]] || value=$fallback
    safe_dir_path "$value" || return 1
    # NUL-delimited output also preserves trailing newlines in path components.
    realpath -z -ms -- "$value"
}

# Reject links at every level, including dangling links. Never resolve a
# manifest-controlled destination by following a link in its parent chain.
safe_dir_path() {
    local path=$1
    while [[ $path != / ]]; do
        if [[ -L $path || ( -e $path && ! -d $path ) ]]; then
            return 1
        fi
        path=${path%/*}
        path=${path:-/}
    done
}

safe_file_path() {
    local path=$1
    safe_dir_path "${path%/*}" &&
        [[ ! -L $path && ( ! -e $path || ( -f $path && -O $path ) ) ]]
}

make_dirs() {
    local path=$1 track=${2:-0} parent mode=700
    [[ -d $path ]] && return 0
    parent=${path%/*}
    make_dirs "${parent:-/}" "$track"
    if [[ $SCOPE == system ]] && (( track )); then mode=755; fi
    if mkdir -m "$mode" -- "$path"; then
        if (( track )); then CREATED_DIRS+=("$path"); fi
    else
        # Another invocation may have created a shared ancestor.
        safe_dir_path "$path" && [[ -d $path ]] || die "Cannot create directory: $path"
    fi
}

valid_id() {
    [[ $1 =~ ^[a-z]+/([A-Za-z0-9_.@-]+/)*[A-Za-z0-9_.@-]+$ && /$1/ != */../* && /$1/ != */./* ]]
}

register_file() {
    local id=$1 src=$2 target=$3
    valid_id "$id" || die "Unsupported inventory path: $id"
    [[ $target != "$REPO_ROOT/"* && $target != "$STATE/"* && $STATE != "$target/"* ]] ||
        die "Destination overlaps the checkout or installer state: $target"
    FILES+=("$id")
    if [[ -n $src ]]; then SOURCE[$id]=$REPO_ROOT/$src; fi
    DEST[$id]=$target
}

inventory() {
    local file relative theme_source=$REPO_ROOT/themes/$GTK_THEME_NAME
    local -a theme_entries
    if [[ $SCOPE == system ]]; then
        for file in yaretsuo-monochrome-theme/Main.qml yaretsuo-monochrome-theme/theme.conf; do
            register_file "system/$file" "$file" "/usr/share/sddm/themes/$file"
        done
        register_file system/sddm.conf sddm.conf "/etc/sddm.conf.d/$PROJECT.conf"
        return
    fi

    for file in fastfetch/config.jsonc gtk-3.0/settings.ini gtk-4.0/settings.ini \
        hypr/hyprland.lua hypr/scripts/wallpaper.sh kitty/kitty.conf mako/config \
        mpv/mpv.conf mpv/scripts/modernx.lua mpv/fonts/Material-Design-Iconic-Font.ttf \
        qt5ct/qt5ct.conf qt5ct/colors/Blackout.conf qt6ct/qt6ct.conf qt6ct/colors/Blackout.conf \
        rofi/config.rasi rofi/theme.rasi swayimg/init.lua waybar/config waybar/style.css \
        yazi/keymap.toml yazi/theme.toml yazi/yazi.toml; do
        register_file "config/$file" "$file" "$CONFIG/$file"
    done

    for file in "$REPO_ROOT"/Pictures/*.png; do
        file=${file#"$REPO_ROOT/"}
        register_file "data/wallpapers/${file##*/}" "$file" "$DATA/wallpapers/${file##*/}"
    done
    for file in Bibata-Modern-Ice/{index.theme,cursor.theme} default/index.theme \
        "$REPO_ROOT"/Bibata-Modern-Ice/cursors/*; do
        file=${file#"$REPO_ROOT/"}
        register_file "data/icons/$file" "$file" "$DATA/icons/$file"
    done
    if [[ $OPERATION == install ]]; then
        safe_dir_path "$theme_source" && [[ -f $theme_source/index.theme &&
            -f $theme_source/gtk-3.0/gtk.css && -f $theme_source/gtk-4.0/gtk.css ]] ||
            die "Missing or unsafe bundled GTK theme: $theme_source"
        mapfile -d '' -t theme_entries < <(shopt -s globstar dotglob nullglob; printf '%s\0' "$theme_source"/**)
        for file in "${theme_entries[@]}"; do
            [[ ! -L $file ]] || die "Unexpected symlink in bundled GTK theme: $file"
            [[ -d $file ]] && continue
            [[ -f $file ]] || die "Not a regular theme file: $file"
            relative=${file#"$theme_source/"}
            register_file "$GTK_THEME_ID/$relative" "${file#"$REPO_ROOT/"}" "$GTK_THEME_PATH/$relative"
        done
    fi
}

digest() {
    local sum
    sum=$(sha256sum) || return
    printf '%s\n' "${sum%% *}"
}

signature() {
    local sum mode
    sum=$(digest < "$1") && mode=$(stat -c '%a' -- "$1") || return
    printf '%s:%s\n' "$sum" "$mode"
}

valid_signature() { [[ $1 =~ ^[a-f0-9]{64}:[0-7]{1,4}$ ]]; }

acquire_lock() {
    safe_dir_path "$STATE" || die "Unsafe state path: $STATE"
    if [[ ! -d $STATE ]]; then
        [[ $OPERATION == install && $DRY_RUN == 0 ]] || return 0
        make_dirs "${STATE%/*}"
        mkdir -m 700 -- "$STATE" || [[ -d $STATE ]] || die "Cannot create state directory: $STATE"
    fi
    safe_dir_path "$STATE" && [[ -O $STATE && $(stat -c '%a' -- "$STATE") == 700 ]] ||
        die "State directory must be owned by the current user with mode 0700: $STATE"
    exec {LOCK_FD}< "$STATE"
    flock -n "$LOCK_FD" || die 'Another deployment operation is in progress.'
}

load_manifest() {
    local checksum actual id deployed set saved index
    local -a entries=()
    safe_file_path "$MANIFEST" || die "Unsafe manifest path: $MANIFEST"
    [[ -e $MANIFEST ]] || return 0
    IFS= read -r checksum < "$MANIFEST" || die 'Invalid manifest header.'
    actual=$(tail -n +2 -- "$MANIFEST" | digest)
    [[ $checksum == "$actual" ]] || die 'Manifest checksum mismatch.'
    mapfile -d '' -t entries < <(tail -n +2 -- "$MANIFEST")
    (( ${#entries[@]} >= 4 && (${#entries[@]} - 4) % 4 == 0 )) || die 'Invalid manifest record count.'
    [[ ${entries[0]} == "$FORMAT" && ${entries[1]} == "$SCOPE" &&
       ${entries[2]} == "$CONFIG" && ${entries[3]} == "$DATA" ]] ||
        die 'Manifest format or deployment roots do not match this invocation.'
    for (( index=4; index<${#entries[@]}; index+=4 )); do
        id=${entries[index]}
        deployed=${entries[index+1]}
        set=${entries[index+2]}
        saved=${entries[index+3]}
        [[ $id =~ ^[a-z]+/[A-Za-z0-9_.@/-]+$ ]] || die 'Invalid manifest path.'
        # Older theme files may be absent from this checkout. Only admit
        # canonical paths inside the single bundled theme's data directory.
        if [[ $SCOPE == user && $id == "$GTK_THEME_ID/"* && ! ${DEST[$id]+yes} ]] && valid_id "$id"; then
            register_file "$id" '' "$GTK_THEME_PATH/${id#"$GTK_THEME_ID/"}"
        fi
        [[ ${DEST[$id]+yes} && ! ${INSTALLED[$id]+yes} ]] || die "Unknown or duplicate manifest path: $id"
        valid_signature "$deployed" || die "Invalid installed signature: $id"
        if [[ -n $set || -n $saved ]]; then
            if [[ ! $set =~ ^\.transaction\.[A-Za-z0-9]{10}$ ]] || ! valid_signature "$saved"; then
                die "Invalid backup record: $id"
            fi
            local backup=$STATE/backups/$set/$id
            safe_file_path "$backup" && [[ -f $backup && $(signature "$backup") == "$saved" ]] ||
                die "Missing or damaged original backup: $id"
        fi
        INSTALLED[$id]=$deployed
        BACKUP_SET[$id]=$set
        BACKUP_SUM[$id]=$saved
    done
}

record_manifest() {
    local id
    {
        printf '%s\0' "$FORMAT" "$SCOPE" "$CONFIG" "$DATA"
        for id in "${FILES[@]}"; do
            if [[ ${INSTALLED[$id]+yes} ]]; then
                printf '%s\0' "$id" "${INSTALLED[$id]}" "${BACKUP_SET[$id]-}" "${BACKUP_SUM[$id]-}"
            fi
        done
    } > "$TRANSACTION/body"
    {
        digest < "$TRANSACTION/body"
        cat -- "$TRANSACTION/body"
    } > "$TRANSACTION/manifest"
}

# QSettings uses quoted strings and UTF-16 hexadecimal escapes in INI values.
qt_setting() {
    local LC_ALL=C.UTF-8
    local value=$1 char index code
    printf '"'
    for (( index=0; index<${#value}; index++ )); do
        char=${value:index:1}
        printf -v code '%d' "'$char"
        if (( code > 65535 )); then
            printf '\\x%04x\\x%04x' "$((0xd800 + ((code - 0x10000) >> 10)))" "$((0xdc00 + ((code - 0x10000) & 1023)))"
        else
            printf '\\x%04x' "$code"
        fi
    done
    printf '"'
}

render() {
    local id=$1 line palette
    case $id in
        config/qt5ct/qt5ct.conf|config/qt6ct/qt6ct.conf)
            palette=${DEST[$id]%/*}/colors/Blackout.conf
            while IFS= read -r line || [[ -n $line ]]; do
                if [[ $line == color_scheme_path=* ]]; then
                    printf 'color_scheme_path='
                    qt_setting "$palette"
                    printf '\n'
                else
                    printf '%s\n' "$line"
                fi
            done < "${SOURCE[$id]}"
            ;;
        *) cat -- "${SOURCE[$id]}" ;;
    esac
}

installed_mode() {
    case $1 in
        config/hypr/scripts/wallpaper.sh) printf '755\n' ;;
        *) printf '644\n' ;;
    esac
}

package_ownership() {
    local listing path
    require_tools pacman
    # Query the package database, including files that are currently absent.
    listing=$(pacman -Qlq | awk '/^\/usr\/share\/sddm\/themes\/|^\/etc\/sddm\.conf\.d\//') ||
        die 'Could not query local package ownership.'
    while IFS= read -r path; do
        [[ -n $path ]] && OWNED_BY_PACKAGE[$path]=1
    done <<< "$listing"
    return 0
}

plan() {
    local id target current desired conflicts=0 existing_parent installing
    for id in "${FILES[@]}"; do
        if [[ $OPERATION == uninstall && ! ${INSTALLED[$id]+yes} ]]; then continue; fi
        target=${DEST[$id]}
        if ! safe_file_path "$target" || [[ ${OWNED_BY_PACKAGE[$target]+yes} ]]; then
            printf 'Conflict: %q is unsafe or package-owned.\n' "$target" >&2
            conflicts=1
            continue
        fi
        current=
        if [[ -f $target ]]; then current=$(signature "$target"); fi
        if [[ ${INSTALLED[$id]+yes} && -n $current && $current != "${INSTALLED[$id]}" ]]; then
            printf 'Preserving modified file: %q\n' "$target"
            conflicts=1
            continue
        fi
        installing=0
        if [[ $OPERATION == install && ${SOURCE[$id]+yes} ]]; then
            installing=1
            if [[ ! -f ${SOURCE[$id]} || -L ${SOURCE[$id]} ]] || ! safe_dir_path "${SOURCE[$id]%/*}"; then
                die "Missing or unsafe source file: ${SOURCE[$id]}"
            fi
            if [[ $SCOPE == system && -n $current && ! ${INSTALLED[$id]+yes} ]]; then
                printf 'Conflict: existing unmanaged system file %q\n' "$target" >&2
                conflicts=1
                continue
            fi
            desired=$(render "$id" | digest)
            desired="$desired:$(installed_mode "$id")"
            [[ $current != "$desired" ]] || continue
        else
            desired=${BACKUP_SUM[$id]-}
        fi
        if [[ -n $current || -n $desired ]]; then
            existing_parent=${target%/*}
            while [[ ! -d $existing_parent ]]; do
                existing_parent=${existing_parent%/*}
                existing_parent=${existing_parent:-/}
            done
            if [[ ! -w $existing_parent || ! -x $existing_parent ]]; then
                printf 'Conflict: directory is not writable: %q\n' "$existing_parent" >&2
                conflicts=1
                continue
            fi
        fi
        BEFORE[$id]=$current
        AFTER[$id]=$desired
        ACTIONS+=("$id")
        if (( installing )) && [[ -n $current && ! ${INSTALLED[$id]+yes} ]]; then
            printf 'Back up and install %q\n' "$target"
        elif (( installing )); then
            printf 'Install %q\n' "$target"
        elif [[ -n $desired ]]; then
            printf 'Restore %q\n' "$target"
        elif [[ -n $current ]]; then
            printf 'Remove %q\n' "$target"
        else
            printf 'Forget absent file %q\n' "$target"
        fi
    done
    if (( conflicts )) && [[ $OPERATION == install ]]; then die 'Resolve the conflicts before installing.'; fi
    CONFLICTS=$conflicts
}

check_gtk_removal() {
    local id target selected
    [[ $SCOPE == user && $OPERATION == uninstall ]] || return 0
    [[ ${AFTER[$GTK_THEME_ID/gtk-3.0/gtk.css]-keep} == '' ||
       ${AFTER[$GTK_THEME_ID/gtk-4.0/gtk.css]-keep} == '' ]] || return 0
    # Even a GSettings read can create dconf files in the runtime directory.
    if (( DRY_RUN )) ||
        ! selected=$(XDG_CONFIG_HOME="$CONFIG" gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null); then
        printf 'If GSettings selects %s, switch to another GTK theme before uninstalling.\n' "$GTK_THEME_NAME"
    elif [[ $selected == "'$GTK_THEME_NAME'" ]]; then
        die "GSettings still selects $GTK_THEME_NAME. Select another GTK theme before uninstalling."
    fi
    for id in config/gtk-3.0/settings.ini config/gtk-4.0/settings.ini config/hypr/hyprland.lua; do
        target=${DEST[$id]}
        if [[ ${AFTER[$id]+yes} ]]; then
            [[ -n ${AFTER[$id]} ]] || continue
            target=$STATE/backups/${BACKUP_SET[$id]}/$id
        fi
        if safe_file_path "$target" && [[ -f $target ]] && grep -Fq -- "$GTK_THEME_NAME" "$target"; then
            printf 'Warning: remaining GTK selection in %q references %s. Select an installed theme.\n' \
                "${DEST[$id]}" "$GTK_THEME_NAME" >&2
        fi
    done
    printf 'Restart Hyprland and GTK apps after removal to load the restored settings.\n'
}

journal() {
    printf '%(%FT%T%z)T %s %s %q\n' -1 "$OPERATION" "$1" "${2-}" >> "$STATE/journal.log"
}

# Write to a temporary file on the destination filesystem, then rename in place.
stage() {
    local target=$1
    STAGED=$(mktemp -- "${target%/*}/.rice.XXXXXXXXXX")
}

apply() {
    local id=$1 target=${DEST[$1]} current='' backup action installing=0
    if [[ $OPERATION == install && ${SOURCE[$id]+yes} ]]; then installing=1; fi
    safe_file_path "$target" || die "Unsafe destination: $target"
    if [[ -f $target ]]; then current=$(signature "$target"); fi
    [[ $current == "${BEFORE[$id]}" ]] || die "Destination changed since preflight: $target"
    if [[ -z $current && -z ${AFTER[$id]} ]]; then
        unset 'INSTALLED[$id]'
        return
    fi
    if [[ -n $current ]]; then
        mkdir -p -- "$TRANSACTION/before/${id%/*}"
        cp -p -- "$target" "$TRANSACTION/before/$id"
        [[ $(signature "$TRANSACTION/before/$id") == "$current" ]] ||
            die "Destination changed while saving rollback data: $target"
    fi
    if (( installing )) && [[ -n $current && ! ${INSTALLED[$id]+yes} ]]; then
        BACKUP_SET[$id]=${TRANSACTION##*/}
        BACKUP_SUM[$id]=$current
        if [[ -z $BACKUP_DIRECTORY ]]; then
            mkdir -p -- "$STATE/backups"
            BACKUP_DIRECTORY=$STATE/backups/${BACKUP_SET[$id]}
            mkdir -- "$BACKUP_DIRECTORY"
        fi
        backup=$BACKUP_DIRECTORY/$id
        mkdir -p -- "${backup%/*}"
        cp -p -- "$TRANSACTION/before/$id" "$backup"
        journal backed-up "$backup"
    fi
    if [[ -n ${AFTER[$id]} ]]; then
        make_dirs "${target%/*}" 1
        stage "$target"
        if (( installing )); then
            render "$id" > "$STAGED"
            chmod "$(installed_mode "$id")" -- "$STAGED"
        else
            cp -p -- "$STATE/backups/${BACKUP_SET[$id]}/$id" "$STAGED"
        fi
        [[ $(signature "$STAGED") == "${AFTER[$id]}" ]] || die "Staged file changed unexpectedly: $target"
    fi
    if (( installing )); then
        action=installing
    elif [[ -n ${AFTER[$id]} ]]; then
        action=restoring
    else
        action=removing
    fi
    safe_file_path "$target" || die "Unsafe destination: $target"
    current=
    if [[ -f $target ]]; then current=$(signature "$target"); fi
    [[ $current == "${BEFORE[$id]}" ]] || die "Destination changed while staging: $target"
    journal "$action" "$target"
    APPLIED+=("$id")
    if [[ -n $STAGED ]]; then
        mv -fT -- "$STAGED" "$target"
        STAGED=
    else
        rm -- "$target"
    fi
    if (( installing )); then
        INSTALLED[$id]=${AFTER[$id]}
    else
        unset 'INSTALLED[$id]'
    fi
}

rollback_one() {
    local id=$1 target=${DEST[$1]} current='' tmp
    safe_file_path "$target" || return 1
    if [[ -f $target ]]; then current=$(signature "$target") || return; fi
    [[ $current != "${BEFORE[$id]}" ]] || return 0
    [[ $current == "${AFTER[$id]}" ]] || return 1
    if [[ -z ${BEFORE[$id]} ]]; then
        rm -- "$target"
    else
        tmp=$(mktemp -- "${target%/*}/.rice.XXXXXXXXXX") || return
        if cp -p -- "$TRANSACTION/before/$id" "$tmp" && mv -fT -- "$tmp" "$target"; then
            return 0
        fi
        rm -f -- "$tmp"
        return 1
    fi
}

finish() {
    local status=$1 index id failed=0
    trap - EXIT
    trap '' HUP INT TERM
    set +e
    if [[ -n $STAGED ]]; then rm -f -- "$STAGED"; fi
    if (( ! COMMITTED )); then
        for (( index=${#APPLIED[@]}-1; index>=0; index-- )); do
            id=${APPLIED[index]}
            if ! rollback_one "$id"; then
                printf 'Could not roll back %q\n' "${DEST[$id]}" >&2
                failed=1
            fi
        done
        for (( index=${#CREATED_DIRS[@]}-1; index>=0; index-- )); do
            rmdir -- "${CREATED_DIRS[index]}" 2>/dev/null
        done
        if (( failed )); then
            journal rollback-incomplete "$TRANSACTION"
        else
            journal rolled-back "$TRANSACTION"
        fi
    fi
    if (( failed )); then
        printf 'Rollback data retained at %q\n' "$TRANSACTION" >&2
    else
        rm -rf -- "${TRANSACTION:?}"
    fi
    exit "$status"
}

deploy() {
    local id pending
    for pending in "$STATE"/.transaction.*; do
        [[ ! -e $pending && ! -L $pending ]] || die "Unfinished transaction requires review: $pending"
    done
    if [[ $OPERATION == uninstall && ! -e $MANIFEST && ! -L $MANIFEST ]]; then
        printf 'No manifest. See README.md for manual migration of older installations.\n'
        return
    fi
    load_manifest
    if [[ $SCOPE == system ]]; then package_ownership; fi
    plan
    check_gtk_removal
    if (( ! DRY_RUN && ${#ACTIONS[@]} > 0 )); then
        safe_file_path "$STATE/journal.log" || die 'Unsafe journal path.'
        safe_dir_path "$STATE/backups" || die 'Unsafe backup directory.'
    fi
    if [[ $OPERATION == install && $SCOPE == user ]] && (( ! CONFIGS_ONLY )); then
        packages all
    fi
    if (( DRY_RUN || ${#ACTIONS[@]} == 0 )); then
        if (( DRY_RUN )); then printf 'Dry run. No changes applied.\n'; else printf 'No file changes required.\n'; fi
        return "$CONFLICTS"
    fi
    TRANSACTION=$(mktemp -d -- "$STATE/.transaction.XXXXXXXXXX")
    trap 'finish "$?"' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    journal begin "$TRANSACTION"
    for id in "${ACTIONS[@]}"; do apply "$id"; done
    record_manifest
    journal ready-to-commit "$MANIFEST"
    # Ignore catchable termination signals during the single commit rename.
    trap '' HUP INT TERM
    mv -fT -- "$TRANSACTION/manifest" "$MANIFEST"
    COMMITTED=1
    journal committed "$MANIFEST" || printf 'Warning: could not log the completed commit.\n' >&2
    printf 'File changes committed. State: %q\n' "$STATE"
    return "$CONFLICTS"
}

main() {
    OPERATION=$1
    shift
    local package_selection='' option
    while (( $# )); do
        option=$1
        shift
        case $option in
            --help|-h) usage "$OPERATION"; return ;;
            --dry-run) DRY_RUN=1 ;;
            --system) SCOPE=system ;;
            --configs-only)
                [[ $OPERATION == install ]] || die 'The --configs-only option is only available for install.'
                CONFIGS_ONLY=1
                ;;
            --packages)
                [[ $OPERATION == install && $# -gt 0 && -z $package_selection && -n $1 ]] ||
                    die 'Expected --packages PROFILE[,PROFILE...] for install.'
                package_selection=$1
                shift
                ;;
            *) die "Unknown option: $option" ;;
        esac
    done

    if (( CONFIGS_ONLY )) && [[ $SCOPE == system || -n $package_selection ]]; then
        die 'The --configs-only option cannot be combined with --system or --packages.'
    fi
    [[ $OSTYPE == linux* ]] || die 'This installer requires Linux.'
    if [[ $SCOPE == system ]]; then
        (( EUID == 0 )) || die 'The explicit --system profile requires an administrator.'
        [[ -z $package_selection ]] || die 'Run package installation separately as a normal user.'
        CONFIG=/etc/sddm.conf.d
        DATA=/usr/share/sddm/themes
        STATE=/var/lib/$PROJECT
        require_tools awk
    else
        (( EUID != 0 )) || die 'Run user deployment as a normal user, without sudo.'
        if [[ -n $package_selection ]]; then packages "$package_selection"; return; fi
        [[ ${HOME:-} == /* && $HOME != / ]] || die 'HOME must be an absolute user directory.'
        require_tools realpath
        IFS= read -r -d '' CONFIG < <(absolute_base "${XDG_CONFIG_HOME:-}" "$HOME/.config") ||
            die 'Unsafe XDG_CONFIG_HOME path.'
        IFS= read -r -d '' DATA < <(absolute_base "${XDG_DATA_HOME:-}" "$HOME/.local/share") ||
            die 'Unsafe XDG_DATA_HOME path.'
        IFS= read -r -d '' STATE < <(absolute_base "${XDG_STATE_HOME:-}" "$HOME/.local/state") ||
            die 'Unsafe XDG_STATE_HOME path.'
        [[ $CONFIG != / && $DATA != / && $STATE != / ]] || die 'XDG roots may not be the filesystem root.'
        GTK_THEME_PATH=$DATA/themes/$GTK_THEME_NAME
        DATA=$DATA/$PROJECT
        STATE=$STATE/$PROJECT
    fi

    require_tools cat chmod cp flock mkdir mktemp mv rm rmdir sha256sum stat tail
    umask 077
    MANIFEST=$STATE/manifest
    inventory
    acquire_lock
    deploy
}
