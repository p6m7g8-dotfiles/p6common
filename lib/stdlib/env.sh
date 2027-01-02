# shellcheck shell=bash

######################################################################
#<
#
# Function: p6_env__debug(msg)
#
#  Args:
#	msg - debug message
#
#>
#/ Synopsis
#/    Emit a namespaced debug message for env helpers.
######################################################################
p6_env__debug() {
    local msg="$1" # debug message

    p6_debug "p6_env: $msg"

    p6_return_void
}

######################################################################
#<
#
# Function: p6_env_export(var, val)
#
#  Args:
#	var - variable name
#	val - variable value
#
#>
#/ Synopsis
#/    Export an environment variable with a value.
######################################################################
p6_env_export() {
    local var="$1" # variable name
    local val="$2" # variable value

    p6_run_code "export $var=\"$val\""

    p6_env__debug "export(): [$var] => [$val]"

    p6_return_void
}

######################################################################
#<
#
# Function: p6_env_export_un(var)
#
#  Args:
#	var - variable name
#
#>
#/ Synopsis
#/    Unset an exported environment variable.
######################################################################
p6_env_export_un() {
    local var="$1" # variable name

    p6_env__debug "export_un(): [$var]"

    unset $var

    p6_return_void
}

######################################################################
#<
#
# Function: p6_env_list(glob)
#
#  Args:
#	glob - grep pattern
#
#>
#/ Synopsis
#/    List environment variables, optionally filtered by a pattern.
######################################################################
p6_env_list() {
    local glob="$1" # grep pattern

    if p6_string_blank "$glob"; then
        env
    else
        env | p6_filter_row_select "$glob"
    fi

    p6_return_void
}

######################################################################
#<
#
# Function: p6_env_list_p6()
#
#>
#/ Synopsis
#/    List all P6-related environment variables.
######################################################################
p6_env_list_p6() {

    p6_env_list "^P6" | p6_filter_sort

    p6_return_void
}

######################################################################
#<
#
# Function: p6_env_unset_from_code(code)
#
#  Args:
#	code - shell code made of assignments, eg 'export A=1' or 'A=1; B="x y"'
#
#>
#/ Synopsis
#/    Unset each variable assigned in a block of shell code.
#/    The code is only scanned, never evaluated: no command substitution runs
#/    and no value is printed. Handles quotes, several assignments per line,
#/    ';' separators, multi line values, blank lines and comments.
######################################################################
p6_env_unset_from_code() {
    local code="$1" # shell code with assignments

    local var
    for var in $(printf '%s\n' "$code" | awk '
function isname(c) { return c ~ /[A-Za-z0-9_]/ }
function skipbt(i,   c) {
    while (i <= n) { c = substr(s, i, 1); i++
        if (c == "\\") i++; else if (c == "`") return i }
    return i
}
function skipq(i, q,   c, d) {
    while (i <= n) { c = substr(s, i, 1); d = substr(s, i, 2)
        if (c == "\\") i += 2
        else if (c == q) return i + 1
        else if (q == "\"" && d == "$(") i = skipparen(i + 2)
        else if (q == "\"" && d == "${") i = skipbrace(i + 2)
        else if (q == "\"" && c == "`") i = skipbt(i + 1)
        else i++ }
    return i
}
function skipany(i, c) {
    if (c == "\\") return i + 2
    if (c == sq) return skipq(i + 1, sq)
    if (c == "\"") return skipq(i + 1, "\"")
    if (c == "`") return skipbt(i + 1)
    if (substr(s, i, 2) == "$(") return skipparen(i + 2)
    if (substr(s, i, 2) == "${") return skipbrace(i + 2)
    return 0
}
function skipparen(i,   c, j) {
    while (i <= n) { c = substr(s, i, 1)
        if (c == ")") return i + 1
        if (c == "(") i = skipparen(i + 1)
        else if ((j = skipany(i, c)) > 0) i = j
        else i++ }
    return i
}
function skipbrace(i,   c, j) {
    while (i <= n) { c = substr(s, i, 1)
        if (c == "}") return i + 1
        if ((j = skipany(i, c)) > 0) i = j
        else i++ }
    return i
}
function skipword(i, val,   c, j) {
    if (val && substr(s, i, 1) == "(") i = skipparen(i + 1)
    while (i <= n) { c = substr(s, i, 1)
        if (c ~ /[ \t\n;&|()<>]/) return i
        if ((j = skipany(i, c)) > 0) i = j
        else i++ }
    return i
}
{ s = s $0 "\n" }
END {
    sq = "\047"; n = length(s); i = 1; cmd = 1
    while (i <= n) {
        c = substr(s, i, 1)
        if (c ~ /[ \t]/) { i++; continue }
        if (c ~ /[\n;&|(){}]/) { cmd = 1; i++; continue }
        if (c == "#") { while (i <= n && substr(s, i, 1) != "\n") i++; continue }
        if (cmd && c !~ /[0-9]/) {
            j = i
            while (j <= n && isname(substr(s, j, 1))) j++
            e = j
            if (substr(s, j, 1) == "+") e++
            if (j > i && substr(s, e, 1) == "=") {
                print substr(s, i, j - i)
                i = skipword(e + 1, 1); continue
            }
        }
        k = skipword(i, 0); if (k == i) k++
        w = substr(s, i, k - i); i = k
        if (cmd && w ~ /^(export|declare|typeset|local|readonly|builtin|command|-[A-Za-z]+)$/) continue
        cmd = 0
    }
}'); do
        p6_env_export_un "$var"
    done

    p6_return_void
}
