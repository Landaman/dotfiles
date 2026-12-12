# Decode static shell words. Expansions have no literal value.
def literal_parts($double_quoted):
  map(
    if .Type == "Lit" then
      .Value
      | if $double_quoted then gsub("\\\\(?<char>[$\u0060\"\\\\\n])"; .char | gsub("\n"; ""))
        else gsub("\\\\(?<char>[\\s\\S])"; .char | gsub("\n"; "")) end
    elif .Type == "SglQuoted" and (.Dollar | not) then .Value
    elif .Type == "DblQuoted" and (.Dollar | not) then (.Parts // []) | literal_parts(true)
    else null
    end
  )
  | if any(.[]; . == null) then null else join("") end;

# Find the first subcommand after options and their values
def subcommand($options):
  .[0] as $word
  | if $word == null then null
    elif ($options | index($word)) != null then .[2:] | subcommand($options)
    elif $word | startswith("-") then .[1:] | subcommand($options)
    else $word
    end;

select(any(
  .. | objects | select(.Type == "CallExpr" and (.Args | length > 0));
  (.Args | map(.Parts | literal_parts(false))) as $args
  | (($args[0] // "") | split("/") | last) == $rule.executable
    and ($args[1:] | subcommand($rule.optionsWithValue)) == $rule.subcommand
))
| {
    hookSpecificOutput: {
      hookEventName: $rule.event,
      additionalContext: $rule.message
    }
  }
