#!/usr/bin/env bats
# Tests of the cars of the Bash implementation (GBTS).

# Every test runs in a subshell and the stubs are single-quoted on purpose
# shellcheck disable=SC2016,SC2030,SC2031

load test_helper

setup() {
    setup_env
}

@test "INI value is read from the section" {
    write_file test.ini \
        'key = top' \
        '[one]' \
        'other = x' \
        '[two]' \
        '  key  =  a = b  ' \
        'key = second' \
        '[three]' \
        'key=c'

    # shellcheck source=/dev/null
    source "$GBT__HOME/sources/gbts/car/_common.sh"

    [ "$(GbtIniValue test.ini two key)" = 'a = b' ]
    [ "$(GbtIniValue test.ini three key)" = 'c' ]
    [ "$(GbtIniValue test.ini one key)" = '' ]
    [ "$(GbtIniValue test.ini missing key)" = '' ]
    [ "$(GbtIniValue missing.ini two key)" = '' ]
}

@test "status is hidden on success" {
    export GBT_CARS=status

    run prompt 0
    [ "$status" -eq 0 ]
    [ "$output" = '' ]
}

@test "status shows the error symbol on failure" {
    export GBT_CARS=status

    run prompt 1
    [ "$output" = ' ✘ ' ]
}

@test "status shows the code and the signal" {
    export GBT_CARS=status
    export GBT_CAR_STATUS_FORMAT='{{ Code }} {{ Signal }}'

    run prompt 130
    [ "$output" = '130 SIGINT' ]
}

@test "status can be displayed on success" {
    export GBT_CARS=status
    export GBT_CAR_STATUS_DISPLAY=1

    run prompt 0
    [ "$output" = ' ✔ ' ]
}

@test "dir shows the current directory" {
    export GBT_CARS=dir
    mkdir -p a/b
    cd a/b

    run prompt
    [ "$output" = ' b ' ]
}

@test "dir shows more directories with depth" {
    export GBT_CARS=dir
    export GBT_CAR_DIR_DEPTH=2
    mkdir -p a/b
    cd a/b

    run prompt
    [ "$output" = ' a/b ' ]
}

@test "dir shortens the parent directories" {
    export GBT_CARS=dir
    export GBT_CAR_DIR_DEPTH=3
    export GBT_CAR_DIR_NONCURLEN=1
    mkdir -p abc/def/ghi
    cd abc/def/ghi

    run prompt
    [ "$output" = ' a/d/ghi ' ]
}

@test "dir shows the home sign in the home directory" {
    export GBT_CARS=dir
    cd "$HOME"

    run prompt
    [ "$output" = ' ~ ' ]
}

@test "dir keeps special characters of the directory name" {
    export GBT_CARS=dir
    mkdir 'a&b\c'
    cd 'a&b\c'

    run prompt
    [ "$output" = ' a&b\c ' ]
}

@test "dir handles spaces and glob characters in the path" {
    export GBT_CARS=dir
    export GBT_CAR_DIR_DEPTH=2
    mkdir -p 'my dir/a*b'
    cd 'my dir/a*b'

    run prompt
    [ "$output" = ' my dir/a*b ' ]
}

@test "git is hidden outside of a repo" {
    export GBT_CARS=git

    run prompt
    [ "$output" = '' ]
}

@test "git shows the branch and the clean status" {
    export GBT_CARS=git
    git init -q -b main repo
    cd repo
    git -c user.name=test -c user.email=test@example.com commit -q --allow-empty -m init

    run prompt
    [ "$output" = $' \ue0a0 main ✔ ' ]
}

@test "git shows the dirty status and the counts" {
    export GBT_CARS=git
    export GBT_CAR_GIT_FORMAT='{{ Head }} {{ Status }}{{ StatusModified }}{{ StatusStaged }}{{ StatusUntracked }}'
    export GBT_CAR_GIT_STATUS_UNTRACKED_FORMAT='{{ StatusUntrackedSymbol }}{{ StatusUntrackedCount }}'
    git init -q -b main repo
    cd repo
    echo a > a
    git add a
    git -c user.name=test -c user.email=test@example.com commit -q -m init
    echo b >> a
    echo c > c
    git add c
    touch u1 u2

    run prompt
    [ "$output" = 'main ✘ ✚ ● …2' ]
}

@test "git shows the tag of a detached head" {
    export GBT_CARS=git
    export GBT_CAR_GIT_FORMAT='{{ Head }}'
    git init -q -b main repo
    cd repo
    git -c user.name=test -c user.email=test@example.com commit -q --allow-empty -m init
    git tag v1.0.0
    git checkout -q --detach

    run prompt
    [ "$output" = 'v1.0.0' ]
}

@test "sign shows the user symbol" {
    export GBT_CARS=sign

    run prompt
    [ "$output" = ' $ ' ]
}

@test "hostname shows the user and the short host name" {
    export GBT_CARS=hostname
    stub hostname 'echo myhost.example.com'

    run prompt
    [ "$output" = " $USER@myhost " ]
}

@test "os shows the symbol of the configured OS" {
    export GBT_CARS=os
    export GBT_CAR_OS_NAME=arch

    run prompt
    [ "$output" = $'  ' ]
}

@test "os shows a question mark for an unknown OS" {
    export GBT_CARS=os
    export GBT_CAR_OS_NAME=unknown

    run prompt
    [ "$output" = ' ? ' ]
}

@test "time shows the date and the time" {
    export GBT_CARS=time
    export GBT__SOURCE_DATE=$STUBS/date
    stub date 'case $1 in "+%a %d %b") echo "Sat 06 Jan" ;; "+%H:%M:%S") echo "23:57:41" ;; esac'

    run prompt
    [ "$output" = ' Sat 06 Jan 23:57:41 ' ]
}

@test "custom shows the output of the command" {
    export GBT_CARS=custom
    export GBT_CAR_CUSTOM_TEXT_CMD='echo hello'

    run prompt
    [ "$output" = ' hello ' ]
}

@test "custom is hidden by the display command" {
    export GBT_CARS=custom
    export GBT_CAR_CUSTOM_TEXT_TEXT=hello
    export GBT_CAR_CUSTOM_DISPLAY_CMD='echo no'

    run prompt
    [ "$output" = '' ]
}

@test "custom cars can be named" {
    export GBT_CARS='customFoo, customBar'
    export GBT_CAR_CUSTOMFOO_TEXT_TEXT=foo
    export GBT_CAR_CUSTOMBAR_TEXT_TEXT=bar
    export GBT_SEPARATOR='|'

    run prompt
    [ "$output" = ' foo | bar ' ]
}

@test "pyvirtenv is hidden without a virtual env" {
    export GBT_CARS=pyvirtenv

    run prompt
    [ "$output" = '' ]
}

@test "pyvirtenv shows the name of the virtual env" {
    export GBT_CARS=pyvirtenv
    export GBT_CAR_PYVIRTENV_FORMAT='{{ Name }}'
    export VIRTUAL_ENV=/path/to/myenv

    run prompt
    [ "$output" = 'myenv' ]
}

@test "exectime shows the duration of the last command" {
    export GBT_CARS=exectime
    export GBT_CAR_EXECTIME_FORMAT='{{ Duration }} {{ Seconds }} {{ Time }}'
    export GBT_CAR_EXECTIME_SECS=1000
    export GBT__SOURCE_DATE=$STUBS/date
    stub date 'echo 4725.25'

    run prompt
    [ "$output" = '1h2m5s 3725 01:02:05' ]
}

@test "exectime shows the subseconds with precision" {
    export GBT_CARS=exectime
    export GBT_CAR_EXECTIME_FORMAT='{{ Duration }} {{ Seconds }} {{ Time }}'
    export GBT_CAR_EXECTIME_PRECISION=2
    export GBT_CAR_EXECTIME_SECS=1000
    export GBT__SOURCE_DATE=$STUBS/date
    stub date 'echo 4725.25'

    run prompt
    [ "$output" = '1h2m5s250ms 3725.25 01:02:05.25' ]
}

@test "aws shows the profile and its region" {
    export GBT_CARS=aws
    export GBT_CAR_AWS_FORMAT='{{ Profile }} {{ Region }}'
    export AWS_PROFILE=test
    write_file "$HOME/.aws/config" '[default]' 'region = eu-west-1' '[profile test]' 'region = eu-west-2'

    run prompt
    [ "$output" = 'test eu-west-2' ]
}

@test "gcp shows the config, account and project" {
    export GBT_CARS=gcp
    export GBT_CAR_GCP_FORMAT='{{ Config }} {{ Account }} {{ Project }}'
    write_file "$HOME/.config/gcloud/active_config" 'test'
    write_file "$HOME/.config/gcloud/configurations/config_test" '[core]' 'account = me@example.com' 'project = my-project'

    run prompt
    [ "$output" = 'test me@example.com my-project' ]
}

@test "gcp uses the project aliases" {
    export GBT_CARS=gcp
    export GBT_CAR_GCP_FORMAT='{{ Project }}'
    export GBT_CAR_GCP_PROJECT_ALIASES='other=o, my-project=mine'
    write_file "$HOME/.config/gcloud/active_config" 'test'
    write_file "$HOME/.config/gcloud/configurations/config_test" '[core]' 'project = my-project'

    run prompt
    [ "$output" = 'mine' ]
}

@test "azure shows the cloud and the defaults group" {
    export GBT_CARS=azure
    export GBT_CAR_AZURE_FORMAT='{{ Cloud }} {{ DefaultsGroup }}'
    write_file "$HOME/.azure/config" '[cloud]' 'name = AzureGermanCloud' '[defaults]' 'group = my-rg'

    run prompt
    [ "$output" = 'AzureGermanCloud my-rg' ]
}

@test "kubectl is hidden without a context" {
    export GBT_CARS=kubectl
    stub kubectl 'exit 1'

    run prompt
    [ "$output" = '' ]
}

@test "kubectl shows the context and the namespace" {
    export GBT_CARS=kubectl
    stub kubectl 'case "$*" in
        "config current-context") echo my-context ;;
        "config get-contexts") printf "CURRENT NAME CLUSTER AUTHINFO NAMESPACE\n* my-context my-cluster my-user my-ns\n" ;;
    esac'

    run prompt
    [ "$output" = ' ⎈ my-context (my-ns) ' ]
}

@test "kubectl uses the default namespace" {
    export GBT_CARS=kubectl
    export GBT_CAR_KUBECTL_FORMAT='{{ Namespace }}'
    stub kubectl 'case "$*" in
        "config current-context") echo my-context ;;
        "config get-contexts") printf "CURRENT NAME CLUSTER AUTHINFO NAMESPACE\n* my-context my-cluster my-user\n" ;;
    esac'

    run prompt
    [ "$output" = 'default' ]
}

@test "unknown cars are ignored" {
    export GBT_CARS='sign, unknown'

    run prompt
    [ "$status" -eq 0 ]
    [ "$output" = ' $ ' ]
}

@test "separator is shown between cars" {
    export GBT_CARS='customA, customB'
    export GBT_CAR_CUSTOMA_TEXT_TEXT=a
    export GBT_CAR_CUSTOMB_TEXT_TEXT=b

    run prompt
    [ "$output" = $' a  b ' ]
}

@test "beginning text is shown before the cars" {
    export GBT_CARS=sign
    export GBT_BEGINNING_TEXT='>'

    run prompt
    [ "$output" = '> $ ' ]
}

@test "car can wrap to the next line" {
    export GBT_CARS='customA, customB'
    export GBT_CAR_CUSTOMA_TEXT_TEXT=a
    export GBT_CAR_CUSTOMB_TEXT_TEXT=b
    export GBT_CAR_CUSTOMB_WRAP=1
    export GBT_SEPARATOR='|'

    run prompt
    [ "$output" = $' a |\n b ' ]
}

@test "right prompt uses the right cars and separator" {
    export GBT_RIGHT=1
    export GBT_RCARS='customA, customB'
    export GBT_CAR_CUSTOMA_TEXT_TEXT=a
    export GBT_CAR_CUSTOMB_TEXT_TEXT=b

    run prompt
    [ "$output" = $' a  b ' ]
}

@test "root formatting applies to the car text" {
    export GBT_CARS=custom
    export GBT_CAR_CUSTOM_FORMAT='a{{ Text }}b'
    export GBT_CAR_CUSTOM_FM=bold
    export GBT_CAR_CUSTOM_TEXT_FM=none
    export GBT_CAR_CUSTOM_TEXT_TEXT=x

    run gbts
    [[ $output == *$'\e[1ma\e[22m'*'x'*$'\e[1mb\e[22m'* ]]
}

@test "bash shell wraps the escape sequences" {
    export GBT_SHELL=bash
    export GBT_CARS=sign

    run gbts
    [[ $output == $'\001\e[0m\002'* ]]
}

@test "zsh shell wraps the escape sequences" {
    export GBT_SHELL=zsh
    export GBT_CARS=sign

    run gbts
    [[ $output == $'%{\e[0m%}'* ]]
}

@test "_bash shell uses escapes expanded by Bash" {
    export GBT_SHELL=_bash
    export GBT_CARS=sign

    run gbts
    [[ $output == '\[\e[0m\]'* ]]
    [[ $output != *$'\e'* ]]
}

@test "multibyte characters are partially wrapped for the bash shell" {
    export GBT_SHELL=bash
    export GBT_CARS=os
    export GBT_CAR_OS_NAME=arch
    export GBT_CAR_OS_FORMAT='{{ Symbol }}'

    run gbts
    [[ $output == *$'\001\xef\x8c\002\x83'* ]]
}

@test "settings are loaded from the config via the gbt binary" {
    export GBT_CARS=custom
    stub gbt '[ "$*" = "-export bash" ] && echo "[ -n \"\${GBT_CAR_CUSTOM_TEXT_TEXT+x}\" ] || export GBT_CAR_CUSTOM_TEXT_TEXT=fromconfig"'

    run prompt
    [ "$output" = ' fromconfig ' ]

    # Env vars take precedence
    GBT_CAR_CUSTOM_TEXT_TEXT=fromenv run prompt
    [ "$output" = ' fromenv ' ]
}
