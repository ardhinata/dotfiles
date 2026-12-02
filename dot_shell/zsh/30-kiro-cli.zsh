# ~/.shell/zsh/30-kiro-cli.zsh
# Default `kiro-cli login` to the organization (AWS IAM Identity Center)
# sign-in. Kiro CLI has no user-level setting for the Identity Center start
# URL and region, so the wrapper passes them on the command line.
# An explicit sign-in flag on the command line disables the defaults.
kiro-cli() {
	if [[ "$1" != "login" ]]; then
		command kiro-cli "$@"
		return
	fi

	shift
	local -a login_args
	login_args=("$@")
	if (( ${login_args[(I)--social*|--license*|--identity-provider*|--region*]} == 0 )); then
		login_args=(
			--license pro
			--identity-provider "https://kbi.awsapps.com/start"
			--region "ap-southeast-1"
			"${login_args[@]}"
		)
	fi
	command kiro-cli login "${login_args[@]}"
}
