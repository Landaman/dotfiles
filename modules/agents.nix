{ lib, ... }:
{
  options.agents = {
    skills = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "User-scoped agent skills. Keyed by skill name, with the full SKILL.md contents as values";
    };

    hooks = lib.mkOption {
      type = lib.types.attrsOf (lib.types.listOf lib.types.attrs);
      default = { };
      description = "User-scoped hooks shared by Codex and Claude Code, keyed by hook event. Codex trusts command hooks declared here. Set an event to an empty list to clear a previously configured event from mutable settings";
    };
  };
}
