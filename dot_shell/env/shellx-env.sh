# ~/.shell/env/shellx-env.sh
# Export the API keys that live in the shellx store.
#
# The store belongs to one machine. Its slug comes from the master key, and
# the master key comes from the nonce in the chezmoi config, so the names in
# it differ from machine to machine. A name that a machine does not have is
# a normal case: `shellx env NAME` exits 2 and prints nothing on stdout.
# The export is skipped then, and the shell starts without the value.
#
# Any other exit means a broken store or a missing master key. The helper's
# message says so. Only an interactive shell reports it, so a script does
# not get noise on every run.
#
# A value that the shell already carries is left alone. A shell that
# inherits it from its parent pays no decryption.
#
# Keep this file POSIX sh. It is sourced by zsh and by bash.

if [ -x "$HOME/.shell/helper/shellx" ]; then
	# xtrace is off across the whole block. The check below expands the
	# value into a variable, so a traced expansion would write the value
	# to the trace log.
	_sx_xtrace=
	case $- in *x*) _sx_xtrace=1; set +x ;; esac

	for _sx_name in JINA_API_KEY; do
		eval "_sx_value=\"\${$_sx_name:-}\""
		if [ -n "$_sx_value" ]; then
			continue
		fi

		_sx_out=$("$HOME/.shell/helper/shellx" env "$_sx_name" 2>&1)
		_sx_rc=$?
		if [ "$_sx_rc" -eq 0 ]; then
			eval "$_sx_out"
		elif [ "$_sx_rc" -ne 2 ]; then
			# Exit 2 is the store without the name. Any other exit is a
			# broken store or a missing master key.
			case $- in
			*i*)
				printf 'shellx: warning: failed to load %s: %s\n' \
					"$_sx_name" "$_sx_out" >&2
				;;
			esac
		fi
	done

	if [ -n "$_sx_xtrace" ]; then
		set -x
	fi
	unset _sx_name _sx_value _sx_out _sx_rc _sx_xtrace
fi
