#!/usr/bin/env zsh
#
# On the first prompt, hooks that prepend to precmd_functions (direnv does)
# must find the terminal, not the instant prompt's /dev/null and log file.

source "${0:A:h}/test-helper.zsh"
zmodload zsh/zpty

tmp=$(mktemp -d)
trap 'rm -rf -- $tmp' EXIT

main() {
	assert_equal $'hook=tty cleanup=gone' "$(first_prompt '')" \
		"a prepended hook should see the terminal, and cleanup should delete itself"
	assert_equal $'user\nhook=blind cleanup=pending' "$(first_prompt 'precmd() { print user >>$out }')" \
		"a user's precmd should be kept, with cleanup falling back to precmd_functions"

	print -- "instant-prompt-hooks tests passed"
}

# Run an interactive zsh with $1, the instant prompt, Impure and a prepended
# probe hook in its zshrc; print what the first prompt recorded.
first_prompt() {
	local out=$tmp/out
	: >$out
	cat >$tmp/.zshrc <<-EOF
		out=$out
		$1
		source $PWD/instant-prompt.zsh
		source $PWD/impure.zsh
		probe() {
			print -n hook= >>\$out
			[[ -t 0 && -t 1 && -t 2 ]] && print -n tty >>\$out || print -n blind >>\$out
			(( \$+functions[prompt_impure_instant_prompt_cleanup] )) && print ' cleanup=pending' >>\$out || print ' cleanup=gone' >>\$out
		}
		precmd_functions=(probe \$precmd_functions)
	EOF

	zpty first_prompt "ZDOTDIR=$tmp TERM=xterm-256color exec zsh -i"
	repeat 100; do
		[[ $(<$out) == *cleanup=* ]] && break
		sleep 0.05
	done
	zpty -d first_prompt
	print -r -- "$(<$out)"
}

main
