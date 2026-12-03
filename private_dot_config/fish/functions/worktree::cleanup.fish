function worktree::cleanup --description "From within a worktree: push if it's a pushable form factor, then remove it (confirm if work would be lost)"
    set -l toplevel (git rev-parse --show-toplevel 2>/dev/null)
    if test -z "$toplevel"
        echo "Not in a git repository" >&2
        return 1
    end

    set -l parts (string match -r "^$HOME/Projects/Worktrees/github\.com/([^/]+)/([^/]+)/(.+)\$" -- $toplevel)
    if test (count $parts) -lt 4
        echo "Not in a worktree under ~/Projects/Worktrees/github.com/<org>/<repo>/<name>: $toplevel" >&2
        return 1
    end
    set -l org $parts[2]
    set -l repo $parts[3]
    set -l name $parts[4]

    set -l repo_root
    for base in $HOME/Projects/RH/github.com $HOME/Projects/Personal/github.com
        if test -e $base/$org/$repo/.git
            set repo_root $base/$org/$repo
            break
        end
    end
    if test -z "$repo_root"
        echo "No canonical working copy under ~/Projects/{RH,Personal}/github.com/$org/$repo" >&2
        return 1
    end

    # Pushable form factors have a dedicated push helper that commits the
    # artifact and force-pushes the branch to origin.
    set -l push_fn
    set -l other_fork_owner
    if string match -qr '^[0-9]+-review$' -- $name
        set push_fn pr::review::push
        set other_fork_owner petr-muller-reviewer
    else if string match -qr '^[0-9]+-triage$' -- $name
        set push_fn issue::triage::push
        set other_fork_owner petr-muller-reviewer
    else if string match -qr '^work-' -- $name
        set other_fork_owner petr-muller-author
    end

    if test -n "$push_fn"
        echo "Pushable worktree ($name) — running $push_fn first..."
        if not $push_fn
            echo "$push_fn failed — will fall back to the work-loss confirmation below." >&2
        end
    end

    # review::push / triage::push (and work::claude's own in-session push)
    # publish to the *bot identity's own fork* for public repos, not to
    # `origin` — see CLAUDE.md's claude-sandbox section. `--not --remotes`
    # only sees locally configured remotes (origin/upstream), so on its own
    # it's blind to commits that only exist on that bot fork and would
    # falsely call them "unpushed". Best-effort fetch that fork's branch so
    # the loss-check matches where things are actually published.
    set -l extra_not
    if test -n "$other_fork_owner"
        set -l private (gh api repos/$org/$repo --jq .private 2>/dev/null)
        if test "$private" != true
            if git -C $toplevel fetch "https://github.com/$other_fork_owner/$repo.git" $name >/dev/null 2>&1
                # No second --not here: it toggles rev-list's exclude/include
                # mode rather than adding to it, so this must stay inside the
                # same --not scope as --remotes below.
                set extra_not FETCH_HEAD
            end
        end
    end

    # What would be lost by removing this worktree now? (.claude/settings.json
    # gets rewritten by Claude Code itself during a session — a lone change
    # there isn't uncommitted work.)
    set -l dirty (git -C $toplevel status --porcelain | string match -rv '\.claude/settings(\.local)?\.json$')
    set -l unpushed (git -C $toplevel rev-list HEAD --not --remotes $extra_not 2>/dev/null)

    if test -n "$dirty"; or test -n "$unpushed"
        echo ""
        echo "Removing $toplevel would lose:"
        if test -n "$dirty"
            echo "  - uncommitted changes:"
            git -C $toplevel status --short | sed 's/^/      /'
        end
        if test -n "$unpushed"
            echo "  - "(count $unpushed)" commit(s) not on any remote:"
            git -C $toplevel log --oneline --no-decorate HEAD --not --remotes | sed 's/^/      /'
        end
        echo ""
        if not gum confirm "Discard the above and remove the worktree?"
            echo "Aborted — worktree kept."
            return 1
        end
    end

    # Work worktrees may hold cluster/registry credentials scoped to this
    # worktree (work::kube::create, work::registry::create) — tear those down while still inside it, before
    # the directory (and the ability to resolve its worktree key) disappears.
    if string match -qr '^work-' -- $name
        work::kube::cleanup
        or echo "work::kube::cleanup failed — you may need to clean up cluster credentials manually (cluster::ro::cleanup)." >&2
        work::registry::cleanup
    end

    # Any worktree type may have opted in to JIRA access
    # (claude::sandbox::jira::enable) — drop the marker too; no-op if it was
    # never enabled.
    claude::sandbox::jira::disable

    # Must leave the worktree before removing it, or cwd becomes invalid.
    cd $repo_root
    or return 1

    echo "Removing worktree $toplevel..."
    git -C $repo_root worktree remove --force $toplevel
    or return 1
    git -C $repo_root worktree prune 2>/dev/null

    echo "Done. Now in $repo_root."
end
