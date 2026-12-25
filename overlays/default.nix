{ rex }:
[
  (import ./rex.nix { inherit rex; })
  (import ./dotrush.nix)
  (import ./clrdbg.nix)
  (import ./herdr-app.nix)
  (import ./ghostty.nix)
  (import ./daisydisk.nix)
  (import ./terraform.nix)
  (import ./tailscale.nix)
  (import ./corepack.nix)
  (import ./catppuccin-zsh-fsh.nix)
  (import ./zoxide-fzf-tmux-session.nix)
  (import ./claude-code.nix)
  (import ./claude-desktop.nix)
  (import ./t3code.nix)
]
