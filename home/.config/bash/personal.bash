# Personal bash customizations. Sourced from ~/.bashrc (setup.sh adds the line).
# Keep machine-specific bits (installer PATH lines, completions) in ~/.bashrc itself.

alias vim=nvim
export PATH="$HOME/.local/bin:$PATH"

# Per-host background colors for ssh, for Ghostty.
# Ghostty has no scripting hooks, so the shell sets the color (OSC 11) and
# resets it (OSC 111) when ssh exits.

# Edit these to match your machines. First match wins.
_ssh_color_for_host() {
  case "$1" in
  *prod*) echo "#3d1414" ;; # red-ish
  *stag*) echo "#3d3214" ;; # amber-ish
  *dev*) echo "#14283d" ;;  # blue-ish
  *)
    # Stable color per host name from a palette
    local palette="#2b1d1d #1d2b1f #1d222b #2b291d #261d2b #1d2b2a"
    local n
    n=$(printf %s "$1" | cksum | awk '{print $1}')
    echo "$palette" | awk -v n="$n" '{print $(n % NF + 1)}'
    ;;
  esac
}

# Send a terminal escape; inside tmux it has to be wrapped so tmux forwards it.
# (Needs tmux 3.3+ and `set -g allow-passthrough on`.)
_ssh_osc() {
  if [ -n "$TMUX" ]; then
    printf '\033Ptmux;\033\033]%s\007\033\\' "$1"
  else
    printf '\033]%s\007' "$1"
  fi
}

ssh() {
  # Resolve the real hostname through ~/.ssh/config, falling back to the last argument
  local host color rc
  host=$(command ssh -G "$@" 2>/dev/null | awk '$1=="hostname"{print $2; exit}')
  [ -z "$host" ] && eval "host=\${$#}"

  if [ -n "$host" ] && [ -t 1 ]; then
    color=$(_ssh_color_for_host "$host")
    _ssh_osc "11;$color"
  fi

  command ssh "$@"
  rc=$?

  [ -t 1 ] && _ssh_osc "111" # restore the theme background
  return $rc
}

# pi, claude, codex and bun are installed by mise (see ~/.config/mise/config.toml),
# so their built-in self-updaters refuse to run or confuse mise. Route updates to mise.
pi() {
  if [[ $1 == update ]]; then
    case "${2:-}" in
    "" | --self | self | pi | --force)
      MISE_MINIMUM_RELEASE_AGE=0 mise up pi
      return
      ;;
    --all)
      MISE_MINIMUM_RELEASE_AGE=0 mise up pi || return
      command pi update --extensions "${@:3}"
      return
      ;;
    esac
  fi
  command pi "$@"
}

claude() {
  if [[ $1 == update || $1 == upgrade ]]; then
    MISE_MINIMUM_RELEASE_AGE=0 mise up claude
    return
  fi
  command claude "$@"
}

codex() {
  if [[ $1 == update ]]; then
    MISE_MINIMUM_RELEASE_AGE=0 mise up codex
    return
  fi
  command codex "$@"
}

bun() {
  if [[ $1 == upgrade && $# -eq 1 ]]; then
    MISE_MINIMUM_RELEASE_AGE=0 mise up bun
    return
  fi
  command bun "$@"
}
