function work::registry::create --description "Hand this work worktree's sandboxed sessions (author identity) push credentials for one container registry"
    argparse 'r/registry=' 'f/file=' 'h/help' -- $argv
    or return 2

    if set -q _flag_help
        echo "Usage: work::registry::create [-r REGISTRY] [-f AUTHFILE]"
        echo ""
        echo "Copies the credentials for ONE registry (default: quay.io) out of a"
        echo "containers/docker auth file into a per-worktree auth file that"
        echo "work::claude / work::codex (author identity) mount read-only as"
        echo "~/.docker/config.json (+ REGISTRY_AUTH_FILE) — read by podman,"
        echo "skopeo, buildah, ko, crane and docker alike."
        echo ""
        echo "  -r REGISTRY  Registry host to extract (default: quay.io). Entries"
        echo "               for REGISTRY and REGISTRY/<namespace>... are copied."
        echo "  -f AUTHFILE  Source auth file. Use this with a Quay robot"
        echo "               account's downloaded docker config.json to scope the"
        echo "               sandbox to that robot's repos. Omitted => YOUR OWN"
        echo "               login, from the first of \$REGISTRY_AUTH_FILE,"
        echo "               \$XDG_RUNTIME_DIR/containers/auth.json,"
        echo "               ~/.config/containers/auth.json, ~/.docker/config.json"
        echo "               that has an entry (run 'podman login REGISTRY' first)."
        echo ""
        echo "Credential helpers (credsStore/credHelpers) aren't supported — the"
        echo "entry must carry an inline 'auth'. Remove with work::registry::cleanup."
        return 0
    end

    set -l toplevel (git rev-parse --show-toplevel 2>/dev/null)
    if test -z "$toplevel"
        echo "Not in a git repository" >&2
        return 1
    end

    set -l parts (string match -r "^$HOME/Projects/Worktrees/github\.com/([^/]+)/([^/]+)/work-([A-Za-z0-9._-]+)\$" -- $toplevel)
    if test (count $parts) -lt 4
        echo "Not in a work worktree (expected ~/Projects/Worktrees/github.com/<org>/<repo>/work-<ID>): $toplevel" >&2
        return 1
    end

    set -l registry quay.io
    set -q _flag_registry; and set registry $_flag_registry

    set -l candidates
    if set -q _flag_file
        set candidates $_flag_file
    else
        set -q REGISTRY_AUTH_FILE; and set -a candidates $REGISTRY_AUTH_FILE
        set -q XDG_RUNTIME_DIR; and set -a candidates $XDG_RUNTIME_DIR/containers/auth.json
        set -a candidates ~/.config/containers/auth.json ~/.docker/config.json
    end

    # Keep only REGISTRY / REGISTRY/<ns>... entries that carry inline auth.
    set -l filter '{auths: ((.auths // {}) | with_entries(select((.key == $r or (.key | startswith($r + "/"))) and (.value.auth // "") != "")))}'

    set -l src
    set -l extracted
    for f in $candidates
        test -f $f; or continue
        set -l out (jq -c --arg r $registry $filter $f 2>/dev/null)
        or continue
        if test (echo $out | jq '.auths | length') -gt 0
            set src $f
            set extracted $out
            break
        end
    end

    if test -z "$src"
        echo "No inline credentials for '$registry' found in: $candidates" >&2
        echo "Run 'podman login $registry' (or pass -f with a robot account's auth file) and retry." >&2
        return 1
    end

    set -l reg_dir ~/.config/claude-sandbox/registry
    mkdir -p $reg_dir
    chmod 700 $reg_dir
    set -l out $reg_dir/(claude::sandbox::_worktree_key $toplevel).auth.json

    set -l old_umask (umask)
    umask 077
    echo $extracted | jq . >$out
    set -l ok $status
    umask $old_umask
    if test $ok -ne 0
        rm -f $out
        echo "Failed to write $out" >&2
        return 1
    end
    chmod 600 $out

    begin
        printf 'registry=%s\n' $registry
        printf 'source=%s\n' $src
        printf 'entries=%s\n' (echo $extracted | jq -r '.auths | keys | join(",")')
    end >$out.meta
    chmod 600 $out.meta

    if not set -q _flag_file
        echo ">> WARNING: delegating YOUR OWN '$registry' login into the sandbox — it can push (and delete) anything you can. Prefer a robot account via -f." >&2
    end
    echo ">> Wrote registry auth for "(echo $extracted | jq -r '.auths | keys | join(", ")')" (from $src): $out"
    echo "   Takes effect on the next work::claude / work::codex launch. Remove: work::registry::cleanup"
end
