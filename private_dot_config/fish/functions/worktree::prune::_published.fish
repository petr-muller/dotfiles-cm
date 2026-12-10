function worktree::prune::_published --description "Internal: if a review/triage worktree holds nothing beyond artifacts already on its remote branch, print where they are"
    set -l wt $argv[1]
    set -l org $argv[2]
    set -l repo $argv[3]
    set -l name $argv[4]

    set -l prefix REVIEW
    if string match -q '*-triage' -- $name
        set prefix TRIAGE
    else if not string match -q '*-review' -- $name
        return 1
    end

    set -l present
    for f in $prefix.md $prefix.html
        if test -f $wt/$f
            set -a present $f
        end
    end
    test (count $present) -gt 0
    or return 1

    # Any other uncommitted change would be lost.
    set -l other (git -C $wt status --porcelain 2>/dev/null | string match -rv "^.. ($prefix\.(md|html)|\.claude/settings(\.local)?\.json)\$")
    test -z "$other"
    or return 1

    # Public repos publish to the reviewer account's fork, private ones to origin.
    for remote in https://github.com/petr-muller-reviewer/$repo.git origin
        env GIT_TERMINAL_PROMPT=0 git -C $wt fetch --quiet $remote $name >/dev/null 2>&1
        or continue
        set -l matches 1
        for f in $present
            set -l theirs (git -C $wt rev-parse --verify --quiet FETCH_HEAD:$f)
            if test "$theirs" != (git -C $wt hash-object $f)
                set matches 0
                break
            end
        end
        if test $matches -eq 1
            if test $remote = origin
                echo origin/$name
            else
                echo petr-muller-reviewer/$repo:$name
            end
            return 0
        end
    end
    return 1
end
