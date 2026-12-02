function codex::sandbox::_handoff --description "Print a prompt suffix pointing a fresh codex session at the previous conversation of <identity>'s sandbox state for <toplevel> (used when the provider changed and `resume` is impossible). Writes a condensed previous-conversation.md (user/assistant text only) into the mounted sessions dir. Prints nothing if there is no earlier session. Internal."
    set -l identity $argv[1]
    set -l toplevel $argv[2]

    set -l worktree_key (claude::sandbox::_worktree_key $toplevel)
    set -l sessions_dir $HOME/.config/claude-sandbox/state/codex-sessions-$identity-$worktree_key
    test -d $sessions_dir
    or return 0

    set -l rollout (find $sessions_dir -type f -name '*.jsonl' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | string replace -r '^\S+ ' '')
    test -n "$rollout"
    or return 0

    set -l out $sessions_dir/previous-conversation.md
    jq -r 'select(.type=="response_item" and .payload.type=="message" and (.payload.role=="user" or .payload.role=="assistant"))
        | "## " + .payload.role + "\n" + ([.payload.content[]? | .text? // empty] | join("\n") | .[0:6000]) + "\n"' $rollout >$out 2>/dev/null
    or return 0
    test -s $out
    or return 0

    echo "A previous Codex session in this worktree ran under a different model provider and can't be resumed. Its condensed conversation (user/assistant messages only, tool calls omitted; the first user message may be injected context) is in /home/claude/.codex/sessions/previous-conversation.md. Read it first and continue that work rather than starting over."
end
