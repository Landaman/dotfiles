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
    "Before adding a commit, inspect the branch history. Which commit does this "
    + "change belong in? Keep one functional, reviewable commit per issue by default. "
    + "Fold follow-up requests, design iterations, polish, and fixes into the commit "
    + "they refine, even on an open PR. Amend HEAD or use git commit --fixup=<sha> "
    + "and autosquash before pushing. If you already made separate commits for these "
    + "iterations, consolidate them now. Only rewrite your own branch work. "
    + "Keep independently reviewable changes separate. After formal GitHub review, "
    + "keep a separate commit per review issue and fold related fixes into it. "
    + "Use an imperative subject around 50 characters and wrap the body at 72. "
    + "Explain why unless the change is very simple, and add an Issue: #<number> "
    + "trailer when an issue exists."
  );
  PostToolUse = hook "PostToolUse" "push" "Checking for a push" (
    "If this push advanced an open PR, does the PR description still match the "
    + "changes and verification? Update it if anything material is stale. "
    + "If the description is accurate, it can remain as-is."
  );
}
