#!/bin/bash
# Test for ~/.shell/env/shellx-env.sh.
#
# Run it from the repo root:
#
#   bash .shell_helper/test_shellx_env.sh
#
# The loader lives in the source tree at dot_shell/env/shellx-env.sh and
# deploys to ~/.shell/env/shellx-env.sh. The test drives the source copy
# against a fake shellx helper, so it never touches the real store.

set -u

repo_root=$(cd "$(dirname "$0")/.." && pwd)
loader="$repo_root/dot_shell/env/shellx-env.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

failures=0
checks=0

check() {
	# check <label> <expected> <actual>
	checks=$((checks + 1))
	if [ "$2" = "$3" ]; then
		printf 'ok   %s\n' "$1"
	else
		printf 'FAIL %s: expected [%s], got [%s]\n' "$1" "$2" "$3"
		failures=$((failures + 1))
	fi
}

# Build a fake home with a fake helper that behaves as $1 says.
# The helper is called as: shellx env NAME
make_home() {
	# $1 = behaviour: present | missing | broken
	rm -rf "$work/home"
	mkdir -p "$work/home/.shell/helper"
	cat >"$work/home/.shell/helper/shellx" <<EOF
#!/bin/sh
case "$1" in
present)
	echo "export JINA_API_KEY=fake_key_value"
	exit 0
	;;
missing)
	echo "shellx: no such variable: JINA_API_KEY" >&2
	exit 2
	;;
broken)
	echo "shellx: master key not found" >&2
	exit 4
	;;
esac
EOF
	chmod +x "$work/home/.shell/helper/shellx"
}

# Run the loader with the fake home and print the value it leaves behind.
load() {
	HOME="$work/home" env -u JINA_API_KEY "$1" -c "
		. '$loader'
		printf 'rc=%s val=[%s]' \"\$?\" \"\$JINA_API_KEY\"
	" 2>"$work/stderr"
}

# 1. A store that has the name: the value is exported.
make_home present
out=$(load bash)
check "present: value is exported" "rc=0 val=[fake_key_value]" "$out"
check "present: nothing on stderr" "" "$(cat "$work/stderr")"

# 2. A store without the name: silent, no value, and the shell still starts.
make_home missing
out=$(load bash)
check "missing: shell starts, no value" "rc=0 val=[]" "$out"
check "missing: no warning on stderr" "" "$(cat "$work/stderr")"

# 3. A broken store: the value is absent and the shell still starts.
make_home broken
out=$(load bash)
check "broken: shell starts, no value" "rc=0 val=[]" "$out"

# 4. A value that is already in the environment is left alone.
make_home present
out=$(HOME="$work/home" JINA_API_KEY=preset bash -c ". '$loader'; printf '%s' \"\$JINA_API_KEY\"")
check "preset: the existing value wins" "preset" "$out"

# 5. xtrace must not write the value to the trace log.
make_home present
HOME="$work/home" env -u JINA_API_KEY bash -c "set -x; . '$loader'" 2>"$work/stderr"
check "xtrace: no value in the trace" "0" \
	"$(grep -c 'fake_key_value' "$work/stderr")"

# 6. zsh loads it too.
if command -v zsh >/dev/null 2>&1; then
	make_home present
	out=$(HOME="$work/home" env -u JINA_API_KEY zsh -c ". '$loader'; printf '%s' \"\$JINA_API_KEY\"")
	check "zsh: value is exported" "fake_key_value" "$out"
fi

# 7. The helper is missing: the shell still starts.
make_home present
rm -f "$work/home/.shell/helper/shellx"
out=$(load bash)
check "no helper: shell starts" "rc=0 val=[]" "$out"

printf '\n%s checks, %s failures\n' "$checks" "$failures"
[ "$failures" -eq 0 ]
