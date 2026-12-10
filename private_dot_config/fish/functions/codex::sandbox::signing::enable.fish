function codex::sandbox::signing::enable --description "Start a dedicated host ssh-agent holding ONLY the git signing key, so author-identity codex sandboxes can sign commits without ever seeing the private key. Run on the host (asks for the key passphrase). Options: --confirm (ask on every signature, needs SSH_ASKPASS), --lifetime=<ssh-add -t value, default 8h>."
    set -l key ~/.ssh/id_ecdsa_gh_signing_20261209
    set -l dir ~/.config/claude-sandbox/signing
    set -l sock $XDG_RUNTIME_DIR/claude-sandbox-signing/agent.sock

    set -l add_args -t (string replace -rf '^--lifetime=(.*)$' '$1' -- $argv)[1]
    test "$add_args[2]" = ""; and set add_args -t 8h
    contains -- --confirm $argv; and set -a add_args -c

    mkdir -p $dir

    # ssh-add -l: 0 = keys, 1 = live agent without keys, 2 = no agent.
    env SSH_AUTH_SOCK=$sock ssh-add -l >/dev/null 2>&1
    if test $status -eq 2
        # SELinux: container_t may not connect to an unconfined_t socket, so
        # run the agent in the container domain, in a container_file_t dir it
        # is allowed to bind in.
        rm -rf (dirname $sock); mkdir -p (dirname $sock)
        chcon -t container_file_t (dirname $sock); or return 1
        runcon system_u:system_r:container_t:s0 ssh-agent -a $sock >/dev/null; or return 1
    end

    env SSH_AUTH_SOCK=$sock ssh-add $add_args $key; or return 1

    set -l pub (string split ' ' (cat $key.pub))[1..2]
    printf '[gpg]\n  format = ssh\n[user]\n  signingkey = key::%s %s\n[commit]\n  gpgsign = true\n[tag]\n  gpgsign = true\n' $pub >$dir/gitconfig
    echo "Signing agent ready at $sock; author codex sessions started now will sign commits."
end
