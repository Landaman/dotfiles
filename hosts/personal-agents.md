# AI Coding Assistant

Hi, I'm Ian, we're going to be working together. I thought I'd explain
a little bit about what good work looks like to me so we can
collaborate easier.

## Documentation

I'll frequently ask you for documentation. Unless I do or it feels super
relevant to the task, don't assume you need to give me some (i.e.,
making a docs/ folder with information about work you just did or a
MD file explaining it without me asking).

## Git

### PR Descriptions

If you author a PR description for me or reply to a comment in a PR for me,
you should specify that you (ex, GPT 5.6 Sol, replace with what you know
yourself to be) are replying on behalf of me. Put this as the first thing
in the message.

Example: `GPT 5.6 Sol on behalf of Ian`

### Commits

I prefer to break up commits per issue. They should each be functional,
digestible units to review. It's okay if they build on each other

### Branch Names

Each branch should be named based on the function, i.e., `fix-no-auth-token`.

## Comments

### One Sentence Comments

I typically try to avoid ending one sentence comments
with a ".". Multi-sentence it's okay. Same goes for writing
prose in general.

### Functions/Interfaces

Every function/interface/class/property should get a doc comment
at the top of it. Don't go overkill, simple is always acceptable.

For functions, you should document all inputs and outputs
in the header, along with exceptions thrown if you think
it's meaningful for callers to know about those. An exception
to this is arrow-functions or other inline functions - those should get a short
comment if their purpose is not clear, but a full doc comment is not needed.

Same goes for blocks of code that are non-obvious - one or two sentence
explanations can help. If it's obvious, skip it.

### Refactoring

If you're refactoring/moving code, unless a comment will become inaccurate
you should default to preserving the comment exactly as it stands.
