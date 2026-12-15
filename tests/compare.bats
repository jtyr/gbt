#!/usr/bin/env bats
# Compares the output of the Go and the Bash implementations.

# Every test runs in a subshell and the stubs are single-quoted on purpose
# shellcheck disable=SC2016,SC2030,SC2031

load test_helper

setup_file() {
    if ! command -v go >/dev/null; then
        skip 'Go is not installed'
    fi

    export GO_GBT=$BATS_FILE_TMPDIR/gbt
    (cd "$GBT_ROOT" && go build -o "$GO_GBT" ./cmd/gbt)
}

setup() {
    if [ ! -x "${GO_GBT-}" ]; then
        skip 'Go binary is not available'
    fi

    setup_env
}

# Removes the non-printing markers of the shells. Bash decorates only some
# bytes of the Unicode characters to fix the cursor position so the markers
# differ from Go by design.
strip_markers() {
    LC_ALL=C sed -e $'s/\x01//g; s/\x02//g' -e 's/%{//g; s/%}//g' -e 's/\\\[//g; s/\\\]//g'
}

# Shows every escape sequence on a separate line to get readable differences.
readable() {
    LC_ALL=C awk '{ gsub(/\033/, "\n\\e"); print $0 "\n<EOL>" }'
}

# Runs both implementations with the given arguments and compares the output
# for all the shells.
compare() {
    local shell go bash

    for shell in plain bash zsh _bash; do
        go=$(GBT_SHELL=$shell "$GO_GBT" "$@" | strip_markers | readable)
        bash=$(GBT_SHELL=$shell gbts "$@" | strip_markers | readable)

        if [ "$go" != "$bash" ]; then
            echo "Output differs for shell '$shell':"
            diff <(echo "$go") <(echo "$bash")
            return 1
        fi
    done
}

# Prepares a Git repo with all the kinds of changes.
git_repo() {
    local g=(git -c user.name=test -c user.email=test@example.com)

    git init -q --bare -b main remote
    git init -q -b main repo
    cd repo || return

    printf '%s\n' a > a
    printf '%s\n' b > b
    printf '%s\n' c > c
    printf '%s\n' d > d
    printf '%s\n' s > s
    git add .
    "${g[@]}" commit -q -m init
    git remote add origin ../remote
    git push -q -u origin main 2>/dev/null

    echo x >> a
    "${g[@]}" commit -q -a -m second
    echo z >> s
    "${g[@]}" stash -q

    echo y >> a
    git rm -q b
    git mv c c2
    echo new > n
    git add n
    echo m >> d
    touch u1 u2
}

@test "default prompt" {
    git_repo
    export GBT_CAR_OS_NAME=linux

    compare 1
}

@test "status car" {
    export GBT_CARS=status
    export GBT_CAR_STATUS_FORMAT=' {{ Code }} {{ Signal }} {{ Symbol }} '

    compare 0
    compare 1
    compare 130
    compare 255

    export GBT_CAR_STATUS_DISPLAY=1
    compare 0
}

@test "dir car" {
    export GBT_CARS=dir
    mkdir -p 'my dir/a*b/x\y/abc'
    cd 'my dir/a*b/x\y/abc'

    compare
    GBT_CAR_DIR_DEPTH=3 compare
    GBT_CAR_DIR_DEPTH=10 GBT_CAR_DIR_NONCURLEN=1 compare
    GBT_CAR_DIR_DIRSEP=' > ' GBT_CAR_DIR_DEPTH=3 compare

    cd "$HOME"
    compare
    GBT_CAR_DIR_HOMESIGN='' compare

    cd /
    compare
}

@test "git car" {
    git_repo
    export GBT_CARS=git
    export GBT_CAR_GIT_FORMAT=' {{ Icon }} {{ Head }} {{ Status }}{{ StatusAdded }}{{ StatusCopied }}{{ StatusDeleted }}{{ StatusIgnored }}{{ StatusModified }}{{ StatusRenamed }}{{ StatusStaged }}{{ StatusUnmerged }}{{ StatusUntracked }}{{ Ahead }}{{ Behind }}{{ Stash }} '

    compare

    local kind
    for kind in ADDED DELETED MODIFIED RENAMED STAGED UNTRACKED; do
        printf -v "GBT_CAR_GIT_STATUS_${kind}_FORMAT" '%s' "{{ Status${kind,,}Symbol }}"
    done

    export GBT_CAR_GIT_STATUS_UNTRACKED_FORMAT='{{ StatusUntrackedSymbol }}{{ StatusUntrackedCount }}'
    export GBT_CAR_GIT_STATUS_MODIFIED_FORMAT='{{ StatusModifiedCount }}'
    export GBT_CAR_GIT_AHEAD_FORMAT='{{ AheadSymbol }}{{ AheadCount }}'
    export GBT_CAR_GIT_STASH_FORMAT='{{ StashSymbol }}{{ StashCount }}'
    export GBT_CAR_GIT_STATUS_UNTRACKED_FG=red
    export GBT_CAR_GIT_STATUS_UNTRACKED_COUNT_FM=bold
    compare

    git -c user.name=test -c user.email=test@example.com stash -q
    compare

    git checkout -q --detach
    compare
}

@test "hostname car" {
    export GBT_CARS=hostname

    compare
    GBT_CAR_HOSTNAME_FORMAT='{{ Host }}' compare
}

@test "os car" {
    export GBT_CARS=os

    local os
    for os in alpine arch centos darwin debian fedora linux opensuse ubuntu windows unknown; do
        GBT_CAR_OS_NAME=$os compare
    done
}

@test "sign car" {
    export GBT_CARS=sign

    compare
    GBT_CAR_SIGN_USER_TEXT='>' GBT_CAR_SIGN_USER_FM=bold compare
}

@test "custom cars" {
    export GBT_CARS='custom, customFoo'
    export GBT_CAR_CUSTOM_TEXT_CMD='echo "a&b"'
    export GBT_CAR_CUSTOMFOO_TEXT_TEXT='foo'
    export GBT_CAR_CUSTOMFOO_BG=red
    export GBT_CAR_CUSTOMFOO_FM=underline

    compare
    GBT_CAR_CUSTOMFOO_DISPLAY_CMD='echo no' compare
}

@test "time car" {
    export GBT_CARS=time
    export GBT_CAR_TIME_DATE_FORMAT='date'
    export GBT_CAR_TIME_TIME_FORMAT='time'

    compare
}

@test "pyvirtenv car" {
    export GBT_CARS=pyvirtenv

    compare
    VIRTUAL_ENV=/path/to/myenv compare
}

@test "aws car" {
    export GBT_CARS=aws
    write_file "$HOME/.aws/config" '[default]' 'region = eu-west-1' '[profile test]' 'region = eu-west-2'

    compare
    AWS_PROFILE='test' compare
    AWS_DEFAULT_REGION=us-east-1 compare
}

@test "gcp car" {
    export GBT_CARS=gcp
    export GBT_CAR_GCP_FORMAT=' {{ Icon }} {{ Config }} {{ Account }} {{ Project }} '
    write_file "$HOME/.config/gcloud/active_config" 'test'
    write_file "$HOME/.config/gcloud/configurations/config_test" '[core]' 'account = me@example.com' 'project = my-project'

    compare
    GBT_CAR_GCP_PROJECT_ALIASES='my-project=mine' compare
}

@test "azure car" {
    export GBT_CARS=azure
    export GBT_CAR_AZURE_FORMAT=' {{ Icon }} {{ Cloud }} {{ DefaultsGroup }} '
    write_file "$HOME/.azure/config" '[cloud]' 'name = AzureGermanCloud' '[defaults]' 'group = my-rg'

    compare
}

@test "kubectl car" {
    export GBT_CARS=kubectl
    stub kubectl 'exit 1'
    compare

    write_file "$HOME/.kube/config" \
        'apiVersion: v1' \
        'kind: Config' \
        'current-context: my-context' \
        'contexts:' \
        '- name: my-context' \
        '  context:' \
        '    cluster: my-cluster' \
        '    user: my-user' \
        '    namespace: my-ns' \
        'clusters: []' \
        'users: []'
    stub kubectl 'case "$*" in
        "config current-context") echo my-context ;;
        "config get-contexts") printf "CURRENT NAME CLUSTER AUTHINFO NAMESPACE\n* my-context my-cluster my-user my-ns\n" ;;
    esac'
    compare
}

@test "separators, wrapping and beginning" {
    export GBT_CARS='customA, customB, customC'
    export GBT_CAR_CUSTOMA_TEXT_TEXT=a
    export GBT_CAR_CUSTOMB_TEXT_TEXT=b
    export GBT_CAR_CUSTOMB_BG=red
    export GBT_CAR_CUSTOMC_TEXT_TEXT=c
    export GBT_CAR_CUSTOMC_WRAP=1
    export GBT_BEGINNING_TEXT='>'
    export GBT_BEGINNING_BG=blue

    compare
    GBT_SEPARATOR='|' compare
    GBT_CAR_BG=green GBT_CAR_FG=black compare
    GBT_CAR_CUSTOMB_DISPLAY=0 compare
    GBT_SEPARATOR_BG=yellow GBT_SEPARATOR_FG=red GBT_SEPARATOR_FM=bold compare
    GBT_CAR_CUSTOMB_SEP='>' GBT_CAR_CUSTOMB_SEP_FG=red compare
    GBT_BEGINNING_FG=red GBT_BEGINNING_FM=bold compare
}

@test "right prompt" {
    export GBT_RCARS='customA, customB'
    export GBT_CAR_CUSTOMA_TEXT_TEXT=a
    export GBT_CAR_CUSTOMB_TEXT_TEXT=b

    local var go bash
    for var in GBT_X= GBT_RSEPARATOR='<' GBT_SEPARATOR='|' GBT_CAR_CUSTOMB_WRAP=1; do
        go=$(env "$var" "$GO_GBT" -right | readable)
        bash=$(env "$var" GBT_RIGHT=1 bash "$GBT__HOME/sources/gbts/gbts" | readable)
        diff <(echo "$go") <(echo "$bash")
    done
}

@test "colors and formats" {
    export GBT_CARS=custom
    export GBT_CAR_CUSTOM_FORMAT=' {{ Text }} x '
    export GBT_CAR_CUSTOM_TEXT_TEXT=t

    local color fm
    for color in default black red green yellow blue magenta cyan light_gray dark_gray light_red light_green light_yellow light_blue light_magenta light_cyan white 123 '10;20;30'; do
        GBT_CAR_CUSTOM_BG=$color GBT_CAR_CUSTOM_TEXT_FG=$color compare
    done

    for fm in none bold dim underline blink invert hide bold,underline; do
        GBT_CAR_CUSTOM_FM=$fm compare
        GBT_CAR_CUSTOM_TEXT_FM=$fm compare
    done

    GBT_FORCE_HIGHER_COLORS=1 GBT_CAR_CUSTOM_BG=red compare
}

@test "config file" {
    # The Bash implementation loads the config via the Go binary
    ln -s "$GO_GBT" "$STUBS/gbt"

    export GBT_CONFIG=$BATS_TEST_TMPDIR/config.yaml
    write_file "$GBT_CONFIG" \
        'cars: [customA, dir, customB]' \
        'separator:' \
        '  value: "|"' \
        '  fg: red' \
        'car:' \
        '  bg: blue' \
        '  dir:' \
        '    depth: 2' \
        '  customA:' \
        '    text:' \
        "      text: \"it's \$HOME\"" \
        '    fm: bold' \
        '  customB:' \
        '    format: " {{ Text }} b "' \
        '    wrap: true'
    mkdir -p a/b
    cd a/b

    compare

    # Env vars take precedence over the config file
    GBT_CAR_DIR_DEPTH=1 compare
}
