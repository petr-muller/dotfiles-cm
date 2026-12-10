function worktree::prune::_idle_days --description "Internal: print the number of whole days since a worktree was last worked in"
    set -l wt $argv[1]
    git -C $wt rev-parse --git-dir >/dev/null 2>&1
    or return 1

    # Signs of activity: worktree creation (its .git file), the last commit,
    # edits to uncommitted files, and Claude sessions. Not the index or reflog:
    # `git status` and bulk maintenance rewrite them without any real work.
    set -l files $wt/.git
    for f in (begin
            git -C $wt diff -z --name-only HEAD
            git -C $wt ls-files -z --others --exclude-standard
        end 2>/dev/null | string split0)
        # Claude Code rewrites its settings on its own.
        if not string match -qr '\.claude/settings(\.local)?\.json$' -- $f
            set -a files $wt/$f
        end
    end
    set -l encoded (string replace -ra '[/.]' - -- $wt)
    set -l sessions $HOME/.claude*/projects/$encoded/*.jsonl
    set -a files $sessions

    # Deleted files make stat fail for that entry only.
    set -l times (stat -c %Y -- $files 2>/dev/null)
    set -a times (git -C $wt log -1 --format=%ct 2>/dev/null)
    test (count $times) -gt 0
    or return 1

    set -l newest (printf '%s\n' $times | sort -nr)[1]
    math -s0 "("(date +%s)" - $newest) / 86400"
end
