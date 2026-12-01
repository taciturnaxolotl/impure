#!/usr/bin/env zsh
#
# A terminal with no terminfo entry (xterm-ghostty on a remote host) must still
# get real escape codes around the placeholder, not literal text.

source "${0:A:h}/test-helper.zsh"
zmodload zsh/zpty

tmp=$(mktemp -d)
trap 'rm -rf -- $tmp' EXIT

main() {
	print -r -- "source $PWD/instant-prompt.zsh" >$tmp/.zshrc
	zpty term "ZDOTDIR=$tmp TERM=impure-no-such-term exec zsh -i"
	local screen= chunk save=$'\e7' clear=$'\e8\e[J' literal="\$'"
	repeat 40; do
		zpty -rt term chunk 2>/dev/null && screen+=$chunk
		[[ $screen == *"$clear"* || $screen == *"$literal"* ]] && break
		sleep 0.05
	done
	zpty -d term

	local wrapped=no leaked=no
	[[ $screen == *"$save"*"$clear"* ]] && wrapped=yes
	[[ $screen == *"$literal"* ]] && leaked=yes
	assert_equal yes $wrapped "the placeholder should be saved with DECSC and cleared with DECRC + ED"
	assert_equal no $leaked "no escape code should be printed as literal \$'...' text"

	print -- "instant-prompt-unknown-term tests passed"
}

main
