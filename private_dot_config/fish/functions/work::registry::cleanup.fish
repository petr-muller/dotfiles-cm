function work::registry::cleanup --description "Remove this work worktree's sandbox container-registry credentials"
    set -l toplevel (git rev-parse --show-toplevel 2>/dev/null)
    if test -z "$toplevel"
        echo "Not in a git repository" >&2
        return 1
    end

    set -l out ~/.config/claude-sandbox/registry/(claude::sandbox::_worktree_key $toplevel).auth.json
    if not test -f $out
        echo ">> No registry auth for this worktree ($out) — nothing to do."
        return 0
    end

    # Copied credentials only — nothing server-side to revoke (revoke a robot
    # token in the Quay UI if you want it dead everywhere).
    rm -f $out $out.meta
    echo ">> Removed registry auth: $out"
end
