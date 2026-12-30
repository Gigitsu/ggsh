#
# Allow calling compdef before the completion system is initialized
#
# Authors
#   Gigitsu <luigi.clemente@gsquare.it>
#

# Nothing to do if compinit already defined the real compdef
(( $+functions[compdef] )) && return 0

typeset -ga _ggsh_compdef_queue=()

# Record the calls, compinit replaces this function with the real one. The completion
# plugin then replays them.
function compdef() {
  _ggsh_compdef_queue+=( "${(j: :)${(@q)@}}" )
}
