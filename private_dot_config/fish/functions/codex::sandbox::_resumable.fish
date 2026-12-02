function codex::sandbox::_resumable --description "Check whether <identity>'s sandbox state has a continuable Codex session for <toplevel>. Internal, used by pr::review::codex, pr::summarize::codex, issue::triage::codex, work::codex before deciding whether to pass `resume --last`. Safe because codex::sandbox::_run keys the mounted sessions dir per identity+worktree, so any session file found here belongs to this worktree."
    set -l identity $argv[1]
    set -l toplevel $argv[2]
    # Optional provider flag the caller is about to use (--openai/--glm/--deepseek, or empty for the default).
    set -l want (string replace -- -- '' "$argv[3]")
    test -n "$want"; or set want enmaas

    set -l worktree_key (claude::sandbox::_worktree_key $toplevel)
    set -l sessions_dir $HOME/.config/claude-sandbox/state/codex-sessions-$identity-$worktree_key

    test -d $sessions_dir
    or return 1

    if test -f $sessions_dir/.provider
        set -l had (cat $sessions_dir/.provider)
        if test "$had" != "$want"
            echo "Existing session used provider '$had', not '$want' (codex can't switch on resume): starting a fresh session." >&2
            return 1
        end
    end

    set -l rollout (find $sessions_dir -type f -name '*.jsonl' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | string replace -r '^\S+ ' '')
    test -n "$rollout"
    or return 1

    # No .provider marker (session predates it, or a different flag set it):
    # fall back to the provider codex itself recorded in the rollout. Codex's
    # provider is `openai` for --openai and `enmaas` for every EnMaaS profile.
    if not test -f $sessions_dir/.provider
        set -l recorded (head -1 $rollout | jq -r '.payload.model_provider // empty' 2>/dev/null)
        set -l want_codex enmaas
        test "$want" = openai; and set want_codex openai
        if test -n "$recorded"; and test "$recorded" != "$want_codex"
            echo "Existing session used provider '$recorded', not '$want_codex' (codex can't switch on resume): starting a fresh session." >&2
            return 1
        end
    end
    return 0
end
