# shellcheck shell=bash

main() {

    . ../p6common/lib/_bootstrap.sh
    p6_bootstrap "../p6common"

    p6_test_setup "29"

    p6_test_start "p6_env__debug"
    (
        p6_test_run "p6_env__debug ping"
        p6_test_assert_run_ok "debug"
    )
    p6_test_finish

    p6_test_start "p6_env_export"
    (
        p6_test_run "p6_env_export FOO bar; printf %s \"\$FOO\""
        p6_test_assert_run_ok "export" 0 "bar"
    )
    p6_test_finish

    p6_test_start "p6_env_export_un"
    (
        p6_test_run "FOO=bar; export FOO; p6_env_export_un FOO; printf %s \"\${FOO:-}\""
        p6_test_assert_run_ok "export_un"
    )
    p6_test_finish

    p6_test_start "p6_env_unset_from_code"
    (
        p6_test_run "U1=a U2=b U3=c U4=d KEEP=k; export U1 U2 U3 U4 KEEP;" \
            "p6_env_unset_from_code 'export U1=1 U2=\"x y\"; U3=z
export U4=q'; printf %s \"\${U1:-}\${U2:-}\${U3:-}\${U4:-}:\$KEEP\""
        p6_test_assert_run_ok "unset_from_code: forms" 0 ":k"
    )
    p6_test_finish

    p6_test_start "p6_env_unset_from_code multi line"
    (
        p6_test_run "U1=a U2=b KEEP=k; export U1 U2 KEEP; p6_env_unset_from_code \"\$(printf '%s\n' \
            '# KEEP=1' '' 'U1=\"line1' '# KEEP=2' 'line2\"' 'export U2=3')\";" \
            "printf %s \"\${U1:-}\${U2:-}:\$KEEP\""
        p6_test_assert_run_ok "unset_from_code: multi line" 0 ":k"
    )
    p6_test_finish

    p6_test_start "p6_env_unset_from_code quoted"
    (
        p6_test_run "U1=a U2=b KEEP=k; export U1 U2 KEEP; p6_env_unset_from_code" \
            "'U1=\"x; KEEP=2\" U2='\\''y \$(z) KEEP=3'\\'';'; printf %s \"\${U1:-}\${U2:-}:\$KEEP\""
        p6_test_assert_run_ok "unset_from_code: quoted" 0 ":k"
    )
    p6_test_finish

    p6_test_start "p6_env_unset_from_code no eval"
    (
        p6_test_run "rm -f P6_UNSET_PROBE; U1=a; export U1; p6_env_unset_from_code" \
            "'U1=\"\$(touch P6_UNSET_PROBE)\" U2=\`touch P6_UNSET_PROBE\`'; [ -e P6_UNSET_PROBE ] && echo EVALED;" \
            "printf %s \"\${U1:-}\""
        p6_test_assert_run_ok "unset_from_code: never evaluates"
    )
    p6_test_finish

    p6_test_start "p6_env_unset_from_code quiet"
    (
        p6_test_run "U1=a; export U1; p6_env_unset_from_code 'export U1=secret'; env | grep -c '^U1='"
        p6_test_assert_run_rc "unset_from_code: nothing left" 1
        p6_test_assert_not_contains "$(p6_test_run_stdout)" "secret" "unset_from_code: value not printed"
    )
    p6_test_finish

    p6_test_start "p6_env_list"
    (
        p6_test_run "P6_TEST_ENV_UNIQUE=bar; export P6_TEST_ENV_UNIQUE; p6_env_list '^P6_TEST_ENV_UNIQUE='"
        p6_test_assert_run_ok "env_list" 0 "P6_TEST_ENV_UNIQUE=bar"
    )
    p6_test_finish

    p6_test_start "p6_env_list_p6"
    (
        p6_test_run "P6_TEST_ENV=1; export P6_TEST_ENV; p6_env_list_p6 | p6_filter_row_select_regex '^P6_TEST_ENV=1$'"
        p6_test_assert_run_ok "env_list_p6" 0 "P6_TEST_ENV=1"
    )
    p6_test_finish

    p6_test_teardown
}

main "$@"
