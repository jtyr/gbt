#!/usr/bin/env bats
# Tests of the forwarding of the prompt to remote shells (sources/gbts/cmd).

# Every test runs in a subshell and the stubs are single-quoted on purpose
# shellcheck disable=SC2016,SC2030,SC2031

load test_helper

setup() {
    setup_env

    REAL_BASH=$(command -v bash)
}

teardown() {
    local conf

    # Remove the config files created by the tests
    if [ -f "$BATS_TEST_TMPDIR/confs" ]; then
        while read -r conf; do
            case $conf in
                /tmp/.gbt.[0-9]*) rm -f "$conf" "$conf.bash" ;;
            esac
        done < "$BATS_TEST_TMPDIR/confs"
    fi
}

# Runs the commands in a new Bash with the forwarding functions loaded.
fwd() {
    "$REAL_BASH" -c "source '$GBT__HOME/sources/gbts/cmd/local.sh'; $*"
}

# Creates an SSH stub which runs the remote command locally. The remote 'bash'
# prints the prompt defined by the rc file instead of starting an interactive
# shell.
stub_ssh() {
    local remote=$BATS_TEST_TMPDIR/remote
    mkdir -p "$remote"

    printf '#!%s\n%s\n' "$REAL_BASH" "
        if [ \"\$1\" = --rcfile ]; then
            echo \"\$2\" >> '$BATS_TEST_TMPDIR/confs'
            exec '$REAL_BASH' -c 'source \"\$1\"; GbtMain 0' _ \"\$2\"
        fi
        exec '$REAL_BASH' \"\$@\"" > "$remote/bash"
    chmod +x "$remote/bash"

    stub ssh "
        echo \"ssh \${*:1:\$#-1}\" >> '$BATS_TEST_TMPDIR/ssh.log'
        PATH='$remote':\$PATH exec '$REAL_BASH' -c \"\${@: -1}\""
}

@test "aliases are defined for all plugins" {
    run fwd alias

    [ "$status" -eq 0 ]

    local plugin
    for plugin in docker gssh kubectl mysql screen ssh su sudo vagrant; do
        [[ $output == *"alias $plugin='gbt_$plugin'"* ]]
    done
}

@test "aliases are defined only for the selected plugins" {
    export GBT__PLUGINS_LOCAL='ssh, sudo'

    run fwd alias

    [ "$output" = "alias ssh='gbt_ssh'"$'\n'"alias sudo='gbt_sudo'" ]
}

@test "aliases can be renamed or disabled" {
    export GBT__SSH_ALIAS=myssh
    export GBT__GSSH_ALIAS=mygssh
    export GBT__PLUGINS_LOCAL=ssh,gssh

    run fwd alias
    [ "$output" = "alias mygssh='gbt_gssh'"$'\n'"alias myssh='gbt_ssh'" ]

    export GBT__AUTO_ALIASES=0

    run fwd alias
    [ "$output" = '' ]
}

@test "sources for the remote side are valid Bash" {
    run fwd gbt__get_sources
    [ "$status" -eq 0 ]

    printf '%s\n' "$output" > sources.sh
    "$REAL_BASH" -n sources.sh

    [[ $output == *"PS1='\$(GbtMain \$?)'"* ]]
    [[ $output == *'function GbtCarDir()'* ]]
    [[ $output == *'function gbt_ssh()'* ]]
    [[ $output == *'function gbt__ssh_theme()'* ]]
}

@test "sources contain only the selected cars" {
    export GBT__CARS_REMOTE='dir, custom'

    run fwd gbt__get_sources

    [[ $output == *'function GbtCarDir()'* ]]
    [[ $output == *'function GbtCarCustom()'* ]]
    [[ $output != *'function GbtCarGit()'* ]]
}

@test "sources fail without GBT__HOME" {
    run "$REAL_BASH" -c "source '$GBT__HOME/sources/gbts/cmd/local.sh'; unset GBT__HOME; gbt__get_sources"

    [ "$status" -eq 1 ]
    [[ $output == *"'GBT__HOME' not defined"* ]]
}

@test "remote command is detected in the SSH arguments" {
    run fwd gbt__is_ssh_command host
    [ "$status" -eq 1 ]

    run fwd gbt__is_ssh_command -p 22 -A host
    [ "$status" -eq 1 ]

    run fwd gbt__is_ssh_command host ls -la
    [ "$status" -eq 0 ]

    run fwd gbt__is_ssh_command -l user -p 22 host uptime
    [ "$status" -eq 0 ]
}

@test "ssh with a remote command is passed through" {
    stub ssh 'echo "ssh $*"'

    run fwd gbt_ssh -p 22 host ls -la

    [ "$status" -eq 0 ]
    [ "$output" = 'ssh -p 22 host ls -la' ]
}

@test "ssh to an ignored host is passed through" {
    stub ssh 'echo "ssh $*"'

    run fwd 'GBT__SSH_IGNORE=(myhost); gbt_ssh myhost'

    [ "$output" = 'ssh myhost' ]
}

@test "ssh forwards the prompt to the remote shell" {
    if ! command -v md5sum >/dev/null; then
        skip 'md5sum is not installed'
    fi

    stub_ssh
    export GBT__THEME_SSH_CARS='custom, dir'
    export GBT_CAR_CUSTOM_TEXT_TEXT=remote
    export GBT_SHELL=plain
    mkdir -p 'a&b'
    cd 'a&b'

    run fwd gbt_ssh myhost

    [ "$status" -eq 0 ]
    [ "$(head -n1 "$BATS_TEST_TMPDIR/ssh.log")" = 'ssh -t myhost' ]
    [[ $(strip_escapes <<< "$output") == *' a&b '* ]]

    # The rc file was created and verified by the MD5 sum
    local conf
    conf=$(head -n1 "$BATS_TEST_TMPDIR/confs")
    [ -f "$conf" ]
    [ -x "$conf.bash" ]
    grep -q 'GBT__CONF_MD5=[0-9a-f]' "$conf"
}

@test "ssh forwards the prompt without the security check" {
    stub_ssh
    export GBT__SOURCE_SEC_DISABLE=1
    export GBT__THEME_SSH_CARS=dir
    mkdir -p remote_dir
    cd remote_dir

    run fwd gbt_ssh myhost

    [ "$status" -eq 0 ]
    [[ $(strip_escapes <<< "$output") == *' remote_dir '* ]]
}

@test "sudo without su is passed through" {
    stub su 'echo "su $*"'
    stub sudo 'echo "sudo $*"'

    run fwd gbt_sudo ls -la

    [ "$output" = 'sudo ls -la' ]
}

@test "sudo su starts the shell with the forwarded prompt" {
    stub su 'echo "su $*"'
    stub sudo '
        echo "sudo $*"
        # Check the shell exists while the command runs
        [ -x "$3" ] && echo "shell exists"'

    run fwd gbt_sudo su - root

    [ "$status" -eq 0 ]
    [[ ${lines[0]} =~ ^sudo\ .*/su\ -s\ /tmp/\.gbt\.[0-9]+\.bash\ -\ root$ ]]
    [ "${lines[1]}" = 'shell exists' ]

    # The temporary files are removed afterwards
    local conf=${lines[0]##* -s }
    conf=${conf%.bash - root}
    [ ! -e "$conf" ]
    [ ! -e "$conf.bash" ]
}

@test "local rc file loads the prompt" {
    run fwd gbt__local_rcfile
    [ "$status" -eq 0 ]

    local conf=$output
    echo "$conf" > "$BATS_TEST_TMPDIR/confs"

    [ -f "$conf" ]
    [ -x "$conf.bash" ]
    grep -q '^export GBT__CONF_MD5=' "$conf"

    export GBT__THEME_REMOTE_CARS=sign
    run "$REAL_BASH" -c "source '$conf'; GbtMain 0"
    [ "$status" -eq 0 ]
    [[ $(strip_escapes <<< "$output") == *'$'* ]]
}

@test "ssh forwards the settings from the config file" {
    stub_ssh
    stub gbt 'echo "[ -n \"\${GBT_CAR_DIR_DEPTH+x}\" ] || export GBT_CAR_DIR_DEPTH='"'"'2'"'"'"'
    export GBT__SOURCE_SEC_DISABLE=1
    export GBT__THEME_SSH_CARS=dir
    mkdir -p a/b
    cd a/b

    run fwd gbt_ssh myhost
    [[ $(strip_escapes <<< "$output") == *' a/b '* ]]

    # The forwarding of the config can be disabled
    GBT__SOURCE_CONFIG=0 run fwd gbt_ssh myhost
    [[ $(strip_escapes <<< "$output") == *' b '* ]]
    [[ $(strip_escapes <<< "$output") != *'a/b'* ]]
}
