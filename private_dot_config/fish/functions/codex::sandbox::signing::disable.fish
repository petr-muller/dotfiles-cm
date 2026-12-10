function codex::sandbox::signing::disable --description "Stop the dedicated signing ssh-agent and stop mounting it into sandboxes."
    set -l sock $XDG_RUNTIME_DIR/claude-sandbox-signing/agent.sock
    rm -f ~/.config/claude-sandbox/signing/gitconfig
    env SSH_AUTH_SOCK=$sock ssh-add -D >/dev/null 2>&1
    pkill -u (id -u) -f "ssh-agent -a $sock"
    rm -rf (dirname $sock)
    echo "Signing agent stopped."
end
