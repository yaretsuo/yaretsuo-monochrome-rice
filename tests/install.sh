#!/usr/bin/env bash
set -euo pipefail

(( EUID != 0 )) || { printf 'Run the tests as an ordinary user.\n' >&2; exit 1; }
REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
PROJECT=yaretsuo-monochrome-rice
TEST_ROOT=$(mktemp -d)
trap 'rm -rf -- "${TEST_ROOT:?}"' EXIT
export LC_ALL=C.UTF-8
original_path=$PATH
passed=0

fail() { printf 'FAIL: %s (%s)\n' "$test_name" "$*" >&2; exit 1; }

expect_failure() {
    local expected=$1
    shift
    if "$@" > "$case_root/output" 2>&1; then fail "unexpected success: $*"; fi
    if ! grep -Fq -- "$expected" "$case_root/output"; then
        cat -- "$case_root/output" >&2
        fail "missing diagnostic: $expected"
    fi
}

same() { cmp -s -- "$1" "$2" || fail "files differ: $1 / $2"; }
absent() { [[ ! -e $1 && ! -L $1 ]] || fail "unexpected path: $1"; }
install() { "$checkout/install.sh" "$@" > "$case_root/output" 2>&1 || { cat "$case_root/output" >&2; fail 'install'; }; }
deploy() { install --configs-only "$@"; }
remove() { "$checkout/uninstall.sh" "$@" > "$case_root/output" 2>&1 || { cat "$case_root/output" >&2; fail 'uninstall'; }; }

fixture() {
    test_name=$1
    case_root="$TEST_ROOT/$((passed+1))"
    checkout="$case_root/checkout"
    export HOME="$case_root/home"
    export XDG_CONFIG_HOME="$case_root/config"
    export XDG_DATA_HOME="$case_root/data"
    export XDG_STATE_HOME="$case_root/state"
    data="$XDG_DATA_HOME/$PROJECT"
    state="$XDG_STATE_HOME/$PROJECT"
    manifest="$state/manifest"
    mkdir -p -- "$checkout" "$HOME"
    # Isolate all tests from the real checkout and make privileged tools fail
    # immediately if a deployment tries to invoke them.
    local path
    for path in install.sh uninstall.sh lib packages fastfetch hypr kitty mako mpv qt5ct qt6ct rofi swayimg waybar yazi \
        Bibata-Modern-Ice default Pictures sddm.conf yaretsuo-monochrome-theme; do
        cp -a -- "$REPO/$path" "$checkout/"
    done
    mkdir "$case_root/bin"
    cat > "$case_root/bin/forbidden" <<'STUB'
#!/usr/bin/env bash
printf 'unexpected privileged command: %s\n' "$0" >&2
printf '%s\n' "$0" >> "$TEST_FORBIDDEN"
exit 100
STUB
    chmod +x "$case_root/bin/forbidden"
    ln -s forbidden "$case_root/bin/sudo"
    ln -s forbidden "$case_root/bin/pacman"
    ln -s forbidden "$case_root/bin/grub-install"
    ln -s forbidden "$case_root/bin/grub-mkconfig"
    ln -s forbidden "$case_root/bin/efibootmgr"
    export TEST_FORBIDDEN="$case_root/forbidden"
    export PATH="$case_root/bin:$original_path"
}

pass() {
    absent "$TEST_FORBIDDEN"
    passed=$((passed + 1))
    printf 'ok %d - %s\n' "$passed" "$test_name"
}

fixture 'clean install and no shell or personal data changes'
printf "alias cp='cp -i'\n" > "$HOME/.bashrc"
cp "$HOME/.bashrc" "$case_root/bashrc"
deploy
same "$checkout/fastfetch/config.jsonc" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
same "$checkout/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
same "$checkout/Pictures/black.png" "$data/wallpapers/black.png"
same "$checkout/Bibata-Modern-Ice/cursors/left_ptr" "$data/icons/Bibata-Modern-Ice/cursors/left_ptr"
[[ -x $XDG_CONFIG_HOME/hypr/scripts/wallpaper.sh && -s $manifest && -s $state/journal.log ]]
same "$HOME/.bashrc" "$case_root/bashrc"
absent "$HOME/Pictures"
absent "$HOME/.icons"
pass

fixture 'reinstall leaves bytes, inode, backups and journal unchanged'
mkdir -p "$XDG_CONFIG_HOME/kitty"
printf 'initial kitty\n' > "$XDG_CONFIG_HOME/kitty/kitty.conf"
deploy
before=$(stat -c '%i %y' "$manifest" "$XDG_CONFIG_HOME/kitty/kitty.conf" "$state/journal.log")
backups=$(find "$state/backups" -type f -print)
deploy
[[ $before == "$(stat -c '%i %y' "$manifest" "$XDG_CONFIG_HOME/kitty/kitty.conf" "$state/journal.log")" ]]
[[ $backups == "$(find "$state/backups" -type f -print)" ]]
pass

fixture 'upgrade refreshes managed files and retains first backup'
mkdir -p "$XDG_CONFIG_HOME/fastfetch" "$XDG_CONFIG_HOME/kitty"
printf '{"modules":["os"]}\n' > "$case_root/original-fastfetch"
cp "$case_root/original-fastfetch" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
printf 'original\n' > "$XDG_CONFIG_HOME/kitty/kitty.conf"
deploy
same "$checkout/fastfetch/config.jsonc" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
printf '\n// updated fixture\n' >> "$checkout/fastfetch/config.jsonc"
printf '\n# updated fixture\n' >> "$checkout/kitty/kitty.conf"
deploy
same "$checkout/fastfetch/config.jsonc" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
same "$checkout/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
[[ $(find "$state/backups" -type f | wc -l) == 2 ]]
remove
same "$case_root/original-fastfetch" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
[[ $(cat "$XDG_CONFIG_HOME/kitty/kitty.conf") == original ]]
pass

fixture 'uninstall removes managed files and leaves adjacent and identical unmanaged files'
mkdir -p "$XDG_CONFIG_HOME/kitty" "$XDG_CONFIG_HOME/waybar"
cp "$checkout/waybar/config" "$XDG_CONFIG_HOME/waybar/config"
printf 'keep\n' > "$XDG_CONFIG_HOME/kitty/local.conf"
deploy
remove
absent "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
absent "$XDG_CONFIG_HOME/kitty/kitty.conf"
absent "$data/wallpapers/black.png"
same "$checkout/waybar/config" "$XDG_CONFIG_HOME/waybar/config"
[[ $(cat "$XDG_CONFIG_HOME/kitty/local.conf") == keep ]]
remove
pass

fixture 'uninstall without manifest is a no-op'
mkdir -p "$XDG_CONFIG_HOME/hypr"
printf 'legacy file\n' > "$XDG_CONFIG_HOME/hypr/hyprland.lua"
remove
grep -Fq 'No manifest' "$case_root/output"
[[ $(cat "$XDG_CONFIG_HOME/hypr/hyprland.lua") == 'legacy file' ]]
absent "$XDG_STATE_HOME"
pass

fixture 'uninstall restores original bytes, mode and timestamp'
mkdir -p "$XDG_CONFIG_HOME/mako"
printf 'original mako\n' > "$XDG_CONFIG_HOME/mako/config"
chmod 640 "$XDG_CONFIG_HOME/mako/config"
touch -t 202412131200 "$XDG_CONFIG_HOME/mako/config"
cp -p "$XDG_CONFIG_HOME/mako/config" "$case_root/original"
deploy
remove
same "$XDG_CONFIG_HOME/mako/config" "$case_root/original"
[[ $(stat -c '%a:%Y' "$XDG_CONFIG_HOME/mako/config") == "$(stat -c '%a:%Y' "$case_root/original")" ]]
[[ $(find "$state/backups" -type f | wc -l) == 1 ]]
pass

fixture 'modified files block upgrades, survive uninstall and can be restored later'
mkdir -p "$XDG_CONFIG_HOME/fastfetch"
printf '{}\n' > "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
deploy
printf '// my changes\n{}\n' > "$case_root/custom-fastfetch"
cp "$case_root/custom-fastfetch" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
expect_failure 'Preserving modified file' "$checkout/install.sh"
expect_failure 'Preserving modified file' "$checkout/uninstall.sh"
same "$case_root/custom-fastfetch" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
absent "$XDG_CONFIG_HOME/mako/config"
mv "$XDG_CONFIG_HOME/fastfetch/config.jsonc" "$case_root/edited"
remove
[[ $(cat "$XDG_CONFIG_HOME/fastfetch/config.jsonc") == '{}' ]]
same "$case_root/custom-fastfetch" "$case_root/edited"
pass

fixture 'mid-install failure rolls back overwritten and newly created files'
mkdir -p "$XDG_CONFIG_HOME/hypr"
printf 'original hyprland\n' > "$XDG_CONFIG_HOME/hypr/hyprland.lua"
cat > "$case_root/bin/mv" <<'STUB'
#!/usr/bin/env bash
if [[ ${*: -1} == "$XDG_CONFIG_HOME/kitty/kitty.conf" ]]; then
    printf 'injected rename failure\n' >&2
    exit 88
fi
exec /usr/bin/mv "$@"
STUB
chmod +x "$case_root/bin/mv"
expect_failure 'injected rename failure' "$checkout/install.sh" --configs-only
absent "$XDG_CONFIG_HOME/fastfetch"
[[ $(cat "$XDG_CONFIG_HOME/hypr/hyprland.lua") == 'original hyprland' ]]
absent "$XDG_CONFIG_HOME/hypr/scripts"
absent "$XDG_CONFIG_HOME/kitty"
absent "$manifest"
grep -Fq 'rolled-back' "$state/journal.log"
rm -- "$case_root/bin/mv"
deploy
pass

fixture 'parallel installer and uninstaller cannot acquire an active deployment lock'
export TEST_READY="$case_root/ready" TEST_RESUME="$case_root/resume"
mkfifo "$TEST_READY" "$TEST_RESUME"
exec 8<> "$TEST_READY" 9<> "$TEST_RESUME"
cat > "$case_root/bin/mv" <<'STUB'
#!/usr/bin/env bash
if [[ ${*: -1} == "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]]; then
    printf 'ready\n' > "$TEST_READY"
    read -r -t 20 reply < "$TEST_RESUME" || exit 99
fi
exec /usr/bin/mv "$@"
STUB
chmod +x "$case_root/bin/mv"
"$checkout/install.sh" --configs-only > "$case_root/first" 2>&1 &
first=$!
if ! read -r -t 20 ready <&8 || [[ $ready != ready ]]; then
    cat "$case_root/first" >&2
    fail 'first installer failed to reach lock test'
fi
expect_failure 'Another deployment operation' "$checkout/install.sh"
expect_failure 'Another deployment operation' "$checkout/uninstall.sh" --dry-run
printf 'resume\n' >&9
wait "$first" || { cat "$case_root/first" >&2; fail 'first installer did not complete'; }
exec 8>&- 9>&-
pass

fixture 'uses custom XDG roots and ignores relative XDG values'
export XDG_CONFIG_HOME="$case_root/custom/config" XDG_DATA_HOME="$case_root/custom/data"
export XDG_STATE_HOME="$case_root/custom/state"
deploy
[[ -f $XDG_CONFIG_HOME/waybar/config && -f $XDG_DATA_HOME/$PROJECT/wallpapers/black.png ]]
[[ -f $XDG_STATE_HOME/$PROJECT/manifest ]]
absent "$HOME/.config"
remove
export XDG_CONFIG_HOME=./relative-config XDG_DATA_HOME=relative-data XDG_STATE_HOME=relative-state
deploy
same "$checkout/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
[[ -f $HOME/.config/waybar/config && -f $HOME/.local/share/$PROJECT/wallpapers/black.png ]]
[[ -f $HOME/.local/state/$PROJECT/manifest ]]
unset XDG_CONFIG_HOME
remove
absent "$HOME/.config/fastfetch/config.jsonc"
pass

fixture 'supports spaces, quotes, glob characters, ampersands and newlines in roots'
export XDG_CONFIG_HOME="$case_root/"$'config & [a] \' " \\ ☃\n'
export XDG_DATA_HOME="$case_root/"$'data # $(literal) !\n'
export XDG_STATE_HOME="$case_root/"$'state * ; {x}\n'
deploy
same "$checkout/rofi/theme.rasi" "$XDG_CONFIG_HOME/rofi/theme.rasi"
grep -Fq '\x0026' "$XDG_CONFIG_HOME/qt6ct/qt6ct.conf"
grep -Fq '\x2603\x000a' "$XDG_CONFIG_HOME/qt5ct/qt5ct.conf"
[[ -f $XDG_STATE_HOME/$PROJECT/manifest ]]
remove
absent "$XDG_CONFIG_HOME/qt6ct/qt6ct.conf"
absent "$XDG_DATA_HOME/$PROJECT/wallpapers/black.png"
pass

fixture 'rejects leaf and parent symlinks, including dangling links'
mkdir -p "$case_root/outside" "$XDG_CONFIG_HOME/kitty"
printf 'keep outside\n' > "$case_root/outside/config"
ln -s "$case_root/outside" "$XDG_CONFIG_HOME/hypr"
ln -s "$case_root/outside/missing" "$XDG_CONFIG_HOME/kitty/kitty.conf"
expect_failure 'Conflict:' "$checkout/install.sh"
absent "$manifest"
[[ -L $XDG_CONFIG_HOME/hypr && -L $XDG_CONFIG_HOME/kitty/kitty.conf ]]
rm "$XDG_CONFIG_HOME/hypr" "$XDG_CONFIG_HOME/kitty/kitty.conf"
deploy
rm "$XDG_CONFIG_HOME/kitty/kitty.conf"
ln -s "$case_root/outside/config" "$XDG_CONFIG_HOME/kitty/kitty.conf"
expect_failure 'Conflict:' "$checkout/uninstall.sh"
[[ -L $XDG_CONFIG_HOME/kitty/kitty.conf && $(cat "$case_root/outside/config") == 'keep outside' ]]
pass

fixture 'dry-run has no filesystem effects for install or uninstall'
deploy --dry-run
grep -Fxq "$(printf 'Install %q' "$XDG_CONFIG_HOME/fastfetch/config.jsonc")" "$case_root/output"
absent "$XDG_STATE_HOME"
absent "$XDG_CONFIG_HOME"
absent "$XDG_DATA_HOME"
deploy
find "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" -printf '%p %i %s %T@\n' | sort > "$case_root/snapshot"
remove --dry-run
deploy --dry-run
find "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" -printf '%p %i %s %T@\n' | sort > "$case_root/after"
same "$case_root/snapshot" "$case_root/after"
pass

fixture 'rejects corrupt, forged out-of-scope and symlinked manifests'
deploy
cp "$manifest" "$case_root/good-manifest"
printf 'corrupt' >> "$manifest"
expect_failure 'Manifest checksum mismatch' "$checkout/uninstall.sh"
tail -n +2 "$case_root/good-manifest" > "$case_root/body"
printf '%s\0' 'config/../outside.file' "$(printf '%064d' 0):644" '' '' >> "$case_root/body"
checksum=$(sha256sum < "$case_root/body")
{ printf '%s\n' "${checksum%% *}"; cat "$case_root/body"; } > "$manifest"
expect_failure 'Unknown or duplicate manifest path' "$checkout/uninstall.sh"
rm "$manifest"
ln -s "$case_root/good-manifest" "$manifest"
expect_failure 'Unsafe manifest path' "$checkout/uninstall.sh"
same "$checkout/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
pass

fixture 'selective package profiles and the administrator profile remain separate'
install --packages core --dry-run
grep -Eq '^Packages: (.* )?wl-clip-persist( |$)' "$case_root/output"
install --packages core,desktop,media,audio,sddm,optional --dry-run
grep -Fq 'hyprland' "$case_root/output"
grep -Fq 'swayimg' "$case_root/output"
if grep -Eq '(^| )(linux|linux-firmware|grub|efibootmgr|base-devel)( |$)' "$case_root/output"; then
    fail 'base operating system packages were selected'
fi
absent "$XDG_STATE_HOME"
expect_failure 'requires an administrator' "$checkout/install.sh" --system
expect_failure 'cannot be combined' "$checkout/install.sh" --configs-only --packages all
pass

fixture 'default resolves and installs all 63 packages before deploying files'
install --dry-run
# SHA-256 of the names in a0b8b7b:install.sh, one package per line in original order.
original_packages=bbcd4af33907c6e052d9b824c8bdefc66dee5029435f9528b11453c22aad63e2
sed -n 's/^Packages: //p' "$case_root/output" | tr ' ' '\n' > "$case_root/plan"
[[ $(wc -l < "$case_root/plan") == 63 ]]
grep -Fxq 'wl-clip-persist' "$case_root/plan"
[[ $(grep -Fxv 'wl-clip-persist' "$case_root/plan" | sha256sum) == "$original_packages  -" ]]
grep -Fxq "$(printf 'Install %q' "$XDG_CONFIG_HOME/fastfetch/config.jsonc")" "$case_root/output"
absent "$XDG_CONFIG_HOME"
absent "$XDG_DATA_HOME"
absent "$XDG_STATE_HOME"

export TEST_RESOLVED="$case_root/resolved" TEST_REQUESTED="$case_root/requested"
export TEST_PACKAGE_FAILURE="$case_root/package-failure"
rm "$case_root/bin/pacman" "$case_root/bin/sudo"
cat > "$case_root/bin/pacman" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == -Si && $2 == -- && $LC_ALL == C ]]
printf '%s\n' "${@:3}" > "$TEST_RESOLVED"
STUB
cat > "$case_root/bin/sudo" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == pacman && $2 == -S && $3 == --needed && $4 == -- && $LC_ALL == C ]]
[[ ! -e $XDG_CONFIG_HOME/kitty/kitty.conf && ! -e $XDG_STATE_HOME/yaretsuo-monochrome-rice/manifest ]]
printf '%s\n' "${@:5}" > "$TEST_REQUESTED"
if [[ -f $TEST_PACKAGE_FAILURE ]]; then exit 42; fi
STUB
chmod +x "$case_root/bin/pacman" "$case_root/bin/sudo"

install --packages all
same "$case_root/plan" "$TEST_RESOLVED"
same "$case_root/plan" "$TEST_REQUESTED"
absent "$XDG_CONFIG_HOME"
absent "$XDG_STATE_HOME"
rm "$TEST_RESOLVED" "$TEST_REQUESTED"

mkdir "$XDG_CONFIG_HOME"
ln -s "$case_root/outside" "$XDG_CONFIG_HOME/kitty"
expect_failure 'Conflict:' "$checkout/install.sh"
absent "$TEST_RESOLVED"
absent "$TEST_REQUESTED"
rm "$XDG_CONFIG_HOME/kitty"

touch "$TEST_PACKAGE_FAILURE"
expect_failure 'Package installation failed' "$checkout/install.sh"
same "$case_root/plan" "$TEST_REQUESTED"
absent "$XDG_CONFIG_HOME/kitty"
absent "$XDG_DATA_HOME"
absent "$manifest"
rm "$TEST_PACKAGE_FAILURE"

install
same "$case_root/plan" "$TEST_RESOLVED"
same "$case_root/plan" "$TEST_REQUESTED"
same "$checkout/fastfetch/config.jsonc" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
same "$checkout/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
[[ -s $manifest ]]
pass

fixture 'wallpaper menu selects bundled assets and prefers a personal file with the same name'
export TEST_AWWW_ARGUMENTS="$case_root/awww-arguments"
cat > "$case_root/bin/rofi" <<'STUB'
#!/usr/bin/env bash
while IFS= read -r line; do :; done
printf '0\n'
STUB
cat > "$case_root/bin/awww" <<'STUB'
#!/usr/bin/env bash
printf '%s\0' "$@" > "$TEST_AWWW_ARGUMENTS"
STUB
chmod +x "$case_root/bin/rofi" "$case_root/bin/awww"
deploy
"$XDG_CONFIG_HOME/hypr/scripts/wallpaper.sh"
mapfile -d '' -t args < "$TEST_AWWW_ARGUMENTS"
[[ ${args[0]} == img && ${args[1]} == "$data/wallpapers/archlinux-clean.png" ]]
[[ ${args[*]:2} == '--transition-type fade --transition-duration 1.5 --transition-fps 60 --transition-bezier 0.16,1,0.3,1' ]]
mkdir "$HOME/Pictures"
cp "$data/wallpapers/archlinux-clean.png" "$HOME/Pictures/"
"$XDG_CONFIG_HOME/hypr/scripts/wallpaper.sh"
mapfile -d '' -t args < "$TEST_AWWW_ARGUMENTS"
[[ ${args[1]} == "$HOME/Pictures/archlinux-clean.png" ]]
pass

# Run the administrator profile only in a user namespace with a read-only
# host filesystem and writable fixtures mounted over all of its destinations.
if command -v bwrap >/dev/null && [[ -d /etc/sddm.conf.d && -d /usr/share/sddm ]] &&
    bwrap --unshare-user --uid 0 --gid 0 --ro-bind / / -- /usr/bin/test -r /etc/passwd 2>/dev/null; then
    fixture 'system profile protects unmanaged and package-owned files inside a mount namespace'
    mkdir -p "$case_root/system/etc" "$case_root/system/share/themes" "$case_root/system/var"
    cat > "$case_root/bin/pacman-query" <<'STUB'
#!/usr/bin/env bash
[[ $* == -Qlq ]] || exit 100
if [[ -f /etc/sddm.conf.d/owned-paths ]]; then
    cat /etc/sddm.conf.d/owned-paths
fi
exit 0
STUB
    chmod +x "$case_root/bin/pacman-query"
    rm "$case_root/bin/pacman"
    ln -s pacman-query "$case_root/bin/pacman"
    system_profile() {
        local script=$1
        shift
        bwrap --unshare-user --uid 0 --gid 0 --ro-bind / / --dev /dev \
            --bind "$case_root/system/etc" /etc/sddm.conf.d \
            --bind "$case_root/system/share" /usr/share/sddm \
            --bind "$case_root/system/var" /var/lib \
            -- "$checkout/$script" --system "$@"
    }

    installed_dropin="$case_root/system/etc/$PROJECT.conf"
    printf 'unmanaged\n' > "$installed_dropin"
    expect_failure 'existing unmanaged system file' system_profile install.sh
    [[ $(cat "$installed_dropin") == unmanaged ]]
    rm "$installed_dropin"
    printf '/etc/sddm.conf.d/%s.conf\n' "$PROJECT" > "$case_root/system/etc/owned-paths"
    expect_failure 'package-owned' system_profile install.sh
    absent "$installed_dropin"
    rm "$case_root/system/etc/owned-paths"

    system_profile install.sh --dry-run > "$case_root/output"
    absent "$installed_dropin"
    system_profile install.sh > "$case_root/output"
    same "$checkout/sddm.conf" "$installed_dropin"
    [[ $(stat -c '%a' "$case_root/system/share/themes/yaretsuo-monochrome-theme") == 755 ]]

    printf '/etc/sddm.conf.d/%s.conf\n' "$PROJECT" > "$case_root/system/etc/owned-paths"
    expect_failure 'package-owned' system_profile uninstall.sh
    same "$checkout/sddm.conf" "$installed_dropin"
    rm "$case_root/system/etc/owned-paths"
    system_profile uninstall.sh > "$case_root/output"
    absent "$installed_dropin"
    pass
else
    printf 'skip - administrator profile requires bubblewrap and SDDM mount points\n'
fi

printf 'All %d scenarios passed.\n' "$passed"
