"""PreToolUse hook for Bash and PowerShell: blocks commands that skip the review.

It avoids mistakes, it is not a security boundary. The Git pre-push hook in
tools/git_hooks/ is the second barrier against pushes to main.
"""

from __future__ import annotations

import json
import re
import shlex
import subprocess
import sys

REVIEWER = "pr-reviewer"
SEPARATORS = re.compile(r"[;&|()\n{}`]+")
SHELLS = ("bash", "sh", "zsh", "pwsh", "powershell")
WRAPPERS = ("sudo", "env", "command", "exec", "time", "nohup", "timeout", "xargs", "&", "$")
# Words of the shell that can go before a command: `if x; then git push`.
KEYWORDS = ("if", "then", "else", "elif", "while", "until", "do", "!")
# They run the text that they receive.
RUNNERS = (*SHELLS, "eval", "cmd", "iex", "invoke-expression")
SUBSTITUTION = re.compile(r"\$\(|`")
CONTINUATION = re.compile(r"[\\`]\r?\n")
API_CALL = re.compile(r"\bgh(\.exe)?\W+api\b")
API_REASON = (
    "gh api only reads (GET): use gh issue and gh pr to write, and open a pull request to "
    "change files or branches"
)
HEREDOC = re.compile(r"<<-?\s*(['\"]?)(\w+)\1([^\n]*)\n.*?^\s*\2\s*$", re.DOTALL | re.MULTILINE)


def simple_commands(command: str) -> list[list[str]] | None:
    """Split a command line into simple commands. None if it cannot be understood."""
    lexer = shlex.shlex(command, posix=True, punctuation_chars=";&|()\n{}`")
    lexer.whitespace = " \t\r"
    lexer.escape = ""  # Windows paths use backslashes.
    lexer.commenters = ""
    lexer.whitespace_split = True
    try:
        tokens = list(lexer)
    except ValueError:
        return None
    commands: list[list[str]] = [[]]
    for token in tokens:
        if SEPARATORS.fullmatch(token):
            commands.append([])
        else:
            commands[-1].append(token)
    return [words for words in commands if words]


def _unwrap(words: list[str]) -> list[str]:
    while words:
        if words[0] in WRAPPERS or words[0] in KEYWORDS or re.match(r"^\w+=|^\d+[smh]?$|^\$$", words[0]):
            words = words[1:]
        elif len(words) > 1 and words[0].startswith("$") and words[1] == "=":
            words = words[2:]  # $r = git push, in PowerShell.
        else:
            break
    return words


def _program(word: str) -> str:
    return re.split(r"[\\/]", word)[-1].lower().removesuffix(".exe").removesuffix(".cmd")


def problem_in(command: str, agent: str, branch: str) -> str | None:
    """Return why the command is blocked, or None."""
    # A command can go on in the next line. It is also read without joining the lines, because
    # in PowerShell a line can end in a backslash that belongs to a path.
    joined = CONTINUATION.sub(" ", command)
    readings = [command] if joined == command else [command, joined]
    for reading in readings:
        if reason := _problem_in_reading(reading, agent, branch):
            return reason
    return None


def _problem_in_reading(command: str, agent: str, branch: str) -> str | None:
    # The body of a heredoc is data, unless a shell runs it.
    text = HEREDOC.sub(
        lambda m: m.group(0) if _feeds_a_shell(command, m.start()) else m.group(3), command
    )
    # Braces separate commands, but not in ${N} nor in {owner}, {repo} and {branch} of gh.
    text = re.sub(r"\{(\w+)\}", lambda m: branch if m.group(1) == "branch" else m.group(1), text)
    commands = simple_commands(text)
    # An escaped quote moves the limits of the arguments, and an option could hide there.
    if API_CALL.search(text) and (commands is None or re.search(r"[\\`][\"']", text)):
        return "this gh api call cannot be checked: write it with single quotes and without escapes"
    if commands is None:
        # Unknown syntax: be strict, a false alarm only costs rewriting the command.
        commands = [re.split(r"[\s'\"]+", part.strip()) for part in SEPARATORS.split(text)]
    for whole in commands:
        # Between double quotes, "$(gh api ...)" also runs. An assignment can have it too.
        for word in whole:
            inner = _substitutions(word)
            if inner and (reason := problem_in(inner, agent, branch)):
                return reason
        words = _unwrap(whole)
        if not words:
            continue
        reason = _problem_in_simple(words, agent, branch)
        if reason:
            return reason
        # Never the other way round: a later switch can fail, so main is not forgotten.
        # Pushing with the branch name (`git push origin feat/x`) always works.
        if _may_enter_main(words):
            branch = "main"
    return None


def _may_enter_main(words: list[str]) -> bool:
    """Whether a switch or a checkout mentions main or the previous branch, which could be main.

    It also matches restoring files from main. That false alarm is harmless: pushing with
    the branch name is always allowed.
    """
    if _program(words[0]) != "git":
        return False
    subcommand, *args = _without_global_options(words[1:]) or [""]
    if subcommand not in ("switch", "checkout"):
        return False
    return any(re.search(r"^(-|@.*|(-[bBcC]|.*=)?main)$", argument) for argument in args)


def _without_global_options(args: list[str]) -> list[str]:
    while args and args[0].startswith("-"):
        args = args[2:] if args[0] in ("-C", "-c", "--git-dir", "--work-tree") else args[1:]
    return args


def _feeds_a_shell(command: str, position: int) -> bool:
    line = command[:position].rpartition("\n")[2]
    first = _unwrap(SEPARATORS.split(line)[-1].split())
    return bool(first) and _program(first[0]) in SHELLS


def _problem_in_simple(words: list[str], agent: str, branch: str) -> str | None:
    program, args = _program(words[0]), words[1:]
    if program in RUNNERS:
        # The text can be one quoted argument, after the options, or the rest of the line.
        while args and args[0].startswith(("-", "/")):
            args = args[1:]
        if reason := problem_in(" ".join(args), agent, branch):
            return reason
    # As a file (tools/merge_pr.py) or as a module (-m merge_pr).
    if any(re.search(r"(^|^-m|[\\/.])merge_pr(\.py)?$", word) for word in words):
        runs_it = program.startswith(("python", "py", "uv")) or program == "merge_pr.py"
        if runs_it and agent != REVIEWER:
            return "only the pr-reviewer subagent runs tools/merge_pr.py (CODING_GUIDELINES §9.5)"
    # At any position: many programs run the command that they receive (xargs, env -u X).
    for position, word in enumerate(words):
        if _program(word) == "gh" and (reason := _problem_in_gh(words[position + 1 :])):
            return reason
    if program == "git":
        return _problem_in_git(args, branch)
    return None


def _substitutions(word: str) -> str:
    """Text of a word that the shell would run, or empty."""
    match = SUBSTITUTION.search(word)
    return word[match.end() :].replace("`", ";").replace(")", ";") if match else ""


def _problem_in_gh(args: list[str]) -> str | None:
    # The repository can be named before the subcommand: gh pr -R owner/repo merge 5.
    subcommands = [
        argument
        for previous, argument in zip(["", *args], args, strict=False)
        if not argument.startswith("-") and previous not in ("-R", "--repo")
    ]
    if subcommands[:2] == ["pr", "merge"]:
        return "pull requests are merged by the reviewer through tools/merge_pr.py, or by the author"
    return _problem_in_api(args) if subcommands[:1] == ["api"] else None


def _problem_in_api(args: list[str]) -> str | None:
    """Block everything that is not a plain read, instead of listing the dangerous calls."""
    methods: list[str] = []
    sends_fields = False
    pending = list(args)
    while pending:
        argument = pending.pop(0)
        # A variable can hold any option.
        if argument.startswith(("$", "@")):
            return API_REASON
        option, value = _api_option(argument)
        if option is None:
            continue
        if value is None and option in API_OPTIONS_WITH_VALUE:
            value = pending.pop(0) if pending else ""
        if option in ("-X", "--method"):
            methods.append((value or "").upper())
        elif option in ("-f", "-F", "--raw-field", "--field"):
            sends_fields = True
        elif option == "--input":
            return API_REASON
        elif option in ("-H", "--header") and "override" in (value or "").lower():
            return API_REASON
    if any(method not in ("GET", "HEAD") for method in methods):
        return API_REASON
    # Without a method, gh sends the fields with POST. GraphQL always needs POST.
    return API_REASON if sends_fields and not methods else None


API_OPTIONS_WITH_VALUE = (
    *("-X", "-f", "-F", "-H", "-q", "-t", "-p"),
    *("--method", "--field", "--raw-field", "--header", "--jq", "--template", "--preview"),
    *("--cache", "--hostname"),
)


def _api_option(argument: str) -> tuple[str | None, str | None]:
    """Option and value of an argument of gh api. The value is None if it is not attached."""
    if argument.startswith("--"):
        option, equals, value = argument.partition("=")
        return option, value if equals else None
    if not re.match(r"-\w", argument):
        return None, None
    # Short options can go together: -iXPUT is -i and -X PUT.
    letters = argument[1:].lstrip("i")
    if not letters:
        return None, None
    return f"-{letters[0]}", letters[1:].removeprefix("=") or None


def _problem_in_git(args: list[str], branch: str) -> str | None:
    sets_hooks = any("core.hookspath" in argument.lower() for argument in args) and len(args) > 2
    if sets_hooks and "--get" not in args:
        return "the Git hooks are configured only by tools/setup.py"
    args = _without_global_options(args)
    if not args:
        return None
    if "--no-verify" in args or (args[0] == "commit" and "-n" in args):
        return "--no-verify skips the hooks"
    if args[0] != "push":
        return None
    if any(option in args for option in ("--all", "--mirror", "--branches")):
        return "this push would include main"
    positional = _positional(args[1:])
    # Git takes the first one as the remote, even with --repo. In that case the command is
    # confusing, so the first one is also checked as if it were a branch.
    refspecs = positional[1:]
    has_repo = any(argument.startswith("--repo") for argument in args)
    named = positional if has_repo else refspecs
    forced = any(re.match(r"--force|-[a-zA-Z]*f", argument) for argument in args[1:])
    if forced or any(spec.startswith("+") for spec in named):
        return "a forced push rewrites history: add a new commit instead"
    targets = [re.sub(r"^(refs/)?heads/", "", s.lstrip("+").split(":")[-1]) for s in named]
    if "main" in targets or (branch == "main" and (not refspecs or {"HEAD", "@"} & set(targets))):
        return "direct push to main: open a pull request (CLAUDE.md, rule 11)"
    return None


PUSH_OPTIONS_WITH_VALUE = (
    "-o",
    "--push-option",
    "--receive-pack",
    "--exec",
    "--repo",
    "--recurse-submodules",
)


def _positional(args: list[str]) -> list[str]:
    """Arguments that are neither options, their values, nor redirections."""
    found: list[str] = []
    skip = False
    for argument in args:
        if skip or argument.startswith("-"):
            skip = not skip and argument in PUSH_OPTIONS_WITH_VALUE
        elif re.match(r"^\d*[<>]", argument):
            skip = bool(re.fullmatch(r"\d*[<>]+", argument))
        else:
            found.append(argument)
    return found


def current_branch(directory: str) -> str:
    result = subprocess.run(
        ["git", "branch", "--show-current"], cwd=directory or None, capture_output=True, text=True, check=False
    )
    return result.stdout.strip()


def main() -> int:
    event = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    command = event.get("tool_input", {}).get("command", "")
    reason = problem_in(command, event.get("agent_type", ""), current_branch(event.get("cwd", "")))
    if reason is None:
        return 0
    sys.stderr.buffer.write(f"BLOCKED: {reason}\n".encode())
    return 2


if __name__ == "__main__":
    sys.exit(main())
