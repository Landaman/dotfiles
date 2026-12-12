{ pkgs, lib }:
let
  hook = event: subcommand: statusMessage: message: [
    {
      matcher = "^Bash$";
      hooks = [
        {
          type = "command";
          command = "${lib.getExe pkgs.bash} ${./command-reminder.sh} ${lib.getExe pkgs.jq} ${lib.getExe pkgs.shfmt} ${
            lib.escapeShellArg (
              builtins.toJSON {
                inherit event subcommand message;
                executable = "git";
                optionsWithValue = [
                  "-C"
                  "-c"
                  "--git-dir"
                  "--work-tree"
                  "--namespace"
                  "--config-env"
                  "--super-prefix"
                ];
              }
            )
          } ${./command-reminder.jq}";
          inherit statusMessage;
        }
      ];
    }
  ];
in
{
  PreToolUse = hook "PreToolUse" "commit" "Checking commit guidance" (
    "Prefer functional, reviewable commits split by issue. Use an imperative "
    + "subject around 50 characters and wrap the body at 72. Explain why unless the "
    + "change is very simple, and add an Issue: #<number> trailer when an issue exists. "
    + "For follow-up fixes, default to fixing up the commit that introduced the "
    + "issue. After formal GitHub review, use a commit per review issue but still group "
    + "fixes that belong together."
  );
  PostToolUse = hook "PostToolUse" "push" "Checking for a push" (
    "If this push advanced an open PR, does the PR description still match the "
    + "changes and verification? Update it if anything material is stale. "
    + "If the description is accurate, it can remain as-is."
  );
}
