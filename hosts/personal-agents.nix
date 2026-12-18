{
  pkgs,
  lib,
  config,
  ...
}:
{
  agents.skills.pr-media = builtins.readFile ../apps/ai/skills/pr-media/SKILL.md;
  agents.hooks = import ../apps/ai/git-workflow-hooks.nix { inherit pkgs lib; };

  home-manager.users.${config.user.username}.programs = {
    codex.context = builtins.readFile ./personal-agents.md;
    claude-code.context = builtins.readFile ./personal-claude.md;
  };
}
