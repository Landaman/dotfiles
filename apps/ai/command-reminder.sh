# Read an agent hook payload and check likely command matches with shfmt
jq=$1
shfmt=$2
rule=$3

# Ignore quoting and escapes in the prefilter so it also admits g'i't and g\it
command=$("$jq" -r --argjson rule "$rule" '
  .tool_input.command
  | strings
  | select(
      gsub("\\\\\n|[\u0027\u0022\\\\]"; "")
      | contains($rule.executable) and contains($rule.subcommand)
    )
')
[[ -n "$command" ]] || exit 0

printf '%s\n' "$command" |
  "$shfmt" -ln=bash --to-json 2>/dev/null |
  "$jq" -c --argjson rule "$rule" -f "$4"
