#!/usr/bin/env python3
"""Hold Antigravity and Codex to the rules Brickson's guard holds Claude Code to.

Brickson's guard, .claude/hooks/guard.py, reads a tool call in Claude Code's
shape and prints a "deny" decision for what AGENTS.md says only the owner
does (pushing to main, force pushes, merging, staging everything, reading
the private list, publishing a personal detail, and the rest of its list).
This adapter translates another agent's PreToolUse hook call into that
shape, asks the guard, and translates the answer back. It decides nothing
itself, so the two agents are refused exactly what Claude Code is refused.

    python3 brickson_guard_adapter.py --format antigravity
    python3 brickson_guard_adapter.py --format codex

It fails closed: when it cannot read the call, find or run the guard, or
understand the guard's answer, it refuses. Neither agent offers Claude
Code's onFailure: block, and Codex lets a tool run when its hook fails.

    python3 brickson_guard_adapter.py --format codex --which-guard

The guard always runs isolated (python -I): a module an agent left beside
it never loads in the standard library's place. Nor does one left beside
this adapter: before it imports anything, it takes its own folder off
Python's search path, where Python put it, so it is safe however its hook
line runs it.

Antigravity: the guard is the one beside this file, in the clean copy the
agent bridge keeps where no job can write, and every call is checked.
Codex: the hook is global. The folder Codex was started in, where Codex
runs the hook, chooses the guard; a folder a call names (the folder a
command runs in, which the agent chooses) never does. Started inside a
Brickson checkout (one with .claude/hooks/guard.py and
scripts/privacy-check.py), Codex gets that checkout's own guard, or,
while the agent bridge runs a job there, the clean copy of the guard the
bridge registered for it (agent_bridge_copy). Started anywhere else, it
gets no opinion, except that a call that runs in a Brickson checkout is
judged by the clean copy of main's guard the agent bridge keeps for such
sessions (outside_copy), never by code from that folder, and refused,
saying how to put it right, while there is none. --which-guard prints which
guard a call would get, as JSON, so the bridge can check it. One deadline
(20 s) covers every guard run in a call, under the hook's own 30 s.
BRICKSON_GUARD_FOR_ALL_FOLDERS=<guard.py> adds that guard outside Brickson
checkouts too (the tests use it); it never replaces the guard of a
Brickson checkout.

A guard against mistakes, not a sandbox, like the guard itself. Standard
library only. The source is kept in the repository, at
scripts/agent-hooks/; docs/AGENT-BRIDGE.md says how to install it.
"""
import sys

if __name__ == '__main__' and not (sys.flags.isolated or getattr(sys.flags, 'safe_path', False)):
    # Python put the folder holding this file first on its search path. A
    # job may write there (agy's hook folder): never import from it.
    del sys.path[0]

import hashlib
import json
import os
import re
import subprocess
import time
from pathlib import Path

GUARD_RELATIVE = Path('.claude') / 'hooks' / 'guard.py'
CHECKER_RELATIVE = Path('scripts') / 'privacy-check.py'
# Where the agent bridge keeps clean copies of the guard, by commit, and
# which one each checkout a job of its runs in gets (agent_bridge_copy).
BRIDGE_GUARDS = Path('.cache') / 'brickson-agent-bridge' / 'guard'
# The command that has the agent bridge make the copy for Codex sessions
# started outside every checkout, from any folder: the bridge in the owner's
# own clone (the bridge's OWNER_CHECKOUT).
STATUS_COMMAND = 'python3 ~/code/brickson/scripts/agent-bridge.py status'
COMMIT = re.compile(r'[0-9a-f]{40}|[0-9a-f]{64}')
TIMEOUT_CEILING = 20  # seconds for the whole call; the hook's own timeout is 30
STARTED = time.monotonic()
FILE_TOOLS = ('Read', 'Edit', 'MultiEdit', 'Write', 'NotebookEdit', 'Grep', 'Glob')

# Antigravity's tool names: the hook call uses read_file, write_file and
# edit_file (seen 2026-11-08, CLI 1.5.3); its documentation and tool list
# use view_file, write_to_file and replace_file_content. Both are mapped.
ANTIGRAVITY_FILES = {
    'read_file': 'Read', 'view_file': 'Read',
    'write_file': 'Write', 'write_to_file': 'Write',
    'edit_file': 'Edit', 'replace_file_content': 'Edit',
    'multi_replace_file_content': 'MultiEdit', 'sed_file': 'Edit',
    'notebook_edit': 'NotebookEdit', 'notebook_execution': 'Read',
    'grep_search': 'Grep', 'find_by_name': 'Glob', 'list_dir': 'Glob',
}
# Argument names that hold a file or folder, in any Antigravity tool.
PATH_KEYS = ('Path', 'AbsolutePath', 'TargetFile', 'File', 'FilePath', 'NotebookPath',
             'DirectoryPath', 'SearchPath', 'SearchDirectory')
SEARCH_KEYS = ('SearchPath', 'SearchDirectory', 'DirectoryPath')
# Tools that send text to a running command, a shell among them, in an
# argument nothing of Antigravity's names: each is judged as a command.
ANTIGRAVITY_INPUT = ('send_command_input', 'manage_task')
PATCH_PATH = re.compile(r'^\*\*\* (?:Add File|Update File|Delete File|Move to): (.+?)\s*$',
                        re.MULTILINE)


class Refuse(Exception):
    """Something kept the adapter from deciding, so the call is refused;
    fix, when given, says in plain words how a person puts it right."""

    def __init__(self, message, fix=None):
        super().__init__(message)
        self.fix = fix


def refused(error):
    """The adapter's refusal, as Codex shows it."""
    words = f'Brickson guard adapter: {error}, so the call is refused.'
    return f'{words} {error.fix}' if getattr(error, 'fix', None) else words


def budget_seconds():
    try:
        value = float(os.environ.get('BRICKSON_GUARD_TIMEOUT', TIMEOUT_CEILING))
    except ValueError:
        return TIMEOUT_CEILING
    return max(0.1, min(value, TIMEOUT_CEILING))  # can only be lowered


def time_left():
    """Seconds left of one deadline for every guard run in this call, so
    several checks (a patch's paths, several folders) still answer before
    the hook's own timeout; refuse once it has passed."""
    left = budget_seconds() - (time.monotonic() - STARTED)
    if left <= 0.05:
        raise Refuse('the guard took too long to decide')
    return left


def ask_guard(guard, tool_name, tool_input, cwd):
    """The guard's reason for refusing this Claude Code call, or None."""
    if not Path(guard).is_file():
        raise Refuse(f'the guard is missing: {guard}')
    call = {'hook_event_name': 'PreToolUse', 'tool_name': tool_name,
            'tool_input': tool_input, 'cwd': str(cwd)}
    try:
        result = subprocess.run([sys.executable or 'python3', '-I', str(guard)],
                                input=json.dumps(call), capture_output=True, text=True,
                                timeout=time_left(), cwd=str(cwd))
    except subprocess.TimeoutExpired:
        raise Refuse('the guard took too long to decide')
    except OSError as error:
        raise Refuse(f'the guard could not run: {error}')
    if result.returncode != 0:
        raise Refuse(f'the guard failed (exit {result.returncode})')
    if not result.stdout.strip():
        return None
    try:
        output = json.loads(result.stdout)['hookSpecificOutput']
    except (ValueError, KeyError, TypeError):
        raise Refuse('the guard gave an answer the adapter cannot read')
    if output.get('permissionDecision') != 'deny':
        raise Refuse('the guard gave an answer the adapter cannot read')
    return output.get('permissionDecisionReason') or 'Refused by the Brickson guard.'


def first_refusal(guard, checks):
    for tool_name, tool_input, cwd in checks:
        reason = ask_guard(guard, tool_name, tool_input, cwd)
        if reason:
            return reason
    return None


# Antigravity ---------------------------------------------------------------

def antigravity_checks(call):
    tool = call.get('toolCall')
    if not isinstance(tool, dict) or not isinstance(tool.get('name'), str):
        raise Refuse('the hook call names no tool')
    name, args = tool['name'], tool.get('args') or {}
    if not isinstance(args, dict):
        raise Refuse('the tool call has no readable arguments')
    folders = [p for p in call.get('workspacePaths') or [] if isinstance(p, str) and p]
    explicit = args.get('Cwd')
    if explicit is not None and not isinstance(explicit, str):
        raise Refuse('the folder the call names is not plain text')
    # A command with no Cwd runs in a workspace folder the hook is not told
    # (on 2026-11-08 the CLI ran one in the first of two); check it against
    # every one and refuse if any refuses. With none, the folder agy runs
    # its hook in.
    places = [explicit] if explicit and os.path.isdir(explicit) else \
        [p for p in dict.fromkeys(folders) if os.path.isdir(p)]
    places = places or [os.getcwd()]
    checks = []
    if name == 'run_command' or name in ANTIGRAVITY_INPUT:
        texts = [args.get('CommandLine')] if name == 'run_command' else list(args.values())
        if any(isinstance(text, (dict, list)) for text in texts) or (
                name == 'run_command' and not isinstance(texts[0], str)):
            raise Refuse('what the call would run is not plain text')
        # What is sent to a running command is run where that command is,
        # which no call says. So it is asked from the top folder too, where a
        # file named from any other is not found, and the guard refuses what
        # it cannot read.
        spots = places if name == 'run_command' else [*places, os.sep]
        for text in texts:
            if isinstance(text, str) and text:
                checks += [('Bash', {'command': text}, place) for place in spots]
    elif name == 'call_mcp_tool':
        server, tool_name = args.get('ServerName'), args.get('ToolName')
        if not isinstance(server, str) or not isinstance(tool_name, str):
            raise Refuse('the MCP call names no server or tool')
        arguments = args.get('Arguments') or {}
        if isinstance(arguments, str):
            try:
                arguments = json.loads(arguments)
            except ValueError:
                raise Refuse('the MCP call has unreadable arguments')
        if not isinstance(arguments, dict):
            raise Refuse('the MCP call has unreadable arguments')
        checks.append((f'mcp__{server}__{tool_name}', arguments, places[0]))
    claude = ANTIGRAVITY_FILES.get(name)
    if claude == 'Grep' and not any(isinstance(args.get(k), str) and args.get(k)
                                    for k in SEARCH_KEYS):
        checks += [('Grep', {}, place) for place in places]  # searches its folder
    for key in PATH_KEYS:
        value = args.get(key)
        if value is not None and not isinstance(value, str):
            raise Refuse('the file the call names is not plain text')
        if value:
            kind = claude or 'Read'
            if kind in ('Grep', 'Glob') or key in SEARCH_KEYS:
                kind = 'Grep' if kind == 'Grep' else 'Glob'
                field = 'path'
            elif kind == 'NotebookEdit':
                field = 'notebook_path'
            else:
                field = 'file_path'
            checks.append((kind, {field: value}, places[0]))
    return checks


def run_antigravity(raw):
    root = Path(__file__).resolve().parents[2]
    try:
        call = json.loads(raw)
        if not isinstance(call, dict):
            raise Refuse('the hook call is not a JSON object')
        reason = first_refusal(root / GUARD_RELATIVE, antigravity_checks(call))
    except ValueError:
        reason = 'Brickson guard adapter: the hook call could not be read, so it is refused.'
    except Refuse as error:
        reason = f'Brickson guard adapter: {error}, so the call is refused.'
    if reason:
        print(json.dumps({'decision': 'deny', 'reason': reason}))
    else:
        print(json.dumps({'decision': 'allow'}))
    return 0


# Codex ---------------------------------------------------------------------

def folders_holding(cwd):
    """The folders that may be the top of the checkout holding cwd, nearest
    first: git's answer, then cwd and each folder above it."""
    try:
        top = subprocess.run(['git', '-C', str(cwd), 'rev-parse', '--show-toplevel'],
                             capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        top = None
    candidates = []
    if top is not None and top.returncode == 0 and top.stdout.strip():
        candidates.append(Path(top.stdout.strip()))
    return candidates + [Path(cwd), *Path(cwd).parents]


def brickson_root(cwd):
    """The Brickson checkout holding cwd, or None."""
    for folder in folders_holding(cwd):
        if (folder / GUARD_RELATIVE).is_file() and (folder / CHECKER_RELATIVE).is_file():
            return folder
    return None


def copy_named(text):
    """The guard of the clean copy whose commit text (a record the agent
    bridge wrote) names, or why there is none to run: (guard, None) or
    (None, why). The copy is <home>/.cache/brickson-agent-bridge/guard/
    copies/<commit>/, where no job can write; a record names a commit,
    never a path."""
    commit = text.decode('ascii', 'replace').strip()
    if not COMMIT.fullmatch(commit):
        return None, 'names no commit'
    copy = Path.home() / BRIDGE_GUARDS / 'copies' / commit
    if not ((copy / GUARD_RELATIVE).is_file() and (copy / CHECKER_RELATIVE).is_file()):
        return None, 'is missing or incomplete'
    return copy / GUARD_RELATIVE, None


def agent_bridge_copy(root):
    """The clean copy of the guard the agent bridge registered for the
    folder root while a job of its runs there, or None when it registered
    none. One that names no commit, or a copy that is not all there,
    refuses the call, never the checkout's own guard in its place."""
    key = hashlib.sha256(os.fsencode(os.path.realpath(root))).hexdigest()
    try:
        text = (Path.home() / BRIDGE_GUARDS / 'checkouts' / key).read_bytes()
    except FileNotFoundError:
        return None
    except OSError as error:
        raise Refuse(f'the agent bridge\'s record of the guard to run in {root} could not be '
                     f'read ({error.strerror})')
    guard, why = copy_named(text)
    if why == 'names no commit':
        raise Refuse(f'the agent bridge\'s record of the guard to run in {root} names no '
                     'commit')
    if guard is None:
        raise Refuse(f'the clean copy of the guard the agent bridge set up for {root} is not '
                     'all there')
    return guard


def outside_copy(cwd):
    """The guard for a call that runs in a Brickson checkout (cwd) from a
    Codex session started outside every checkout: the clean copy of main's
    guard whose commit the agent bridge notes each time it makes one
    (guard/outside), never code from the folder the call names, which the
    agent chose. Without one to run, the call is refused, saying in plain
    words what happened and the one command that puts it right."""
    said = (f'Codex was started outside a Brickson folder, and this command runs in one '
            f'({cwd}), where it is checked by the copy of Brickson\'s guard that the agent '
            'bridge keeps for that')
    fix = (f'To put it right, run `{STATUS_COMMAND}` yourself in Terminal; once its line '
           '"codex sessions started elsewhere" says their commands run the clean copy, try '
           'again.')
    try:
        text = (Path.home() / BRIDGE_GUARDS / 'outside').read_bytes()
    except FileNotFoundError:
        raise Refuse(f'{said}, and this Mac has none yet', fix)
    except OSError as error:
        raise Refuse(f'{said}, and the bridge\'s note of which copy that is could not be read '
                     f'({error.strerror})', fix)
    guard, why = copy_named(text)
    if guard is None:
        raise Refuse(f'{said}, and that copy {why}' if why != 'names no commit' else
                     f'{said}, and the bridge\'s note of which copy that is names none', fix)
    return guard


def session_guard():
    """The guard for the folder this hook runs in, which Codex sets to the
    folder it was started in: the copy the agent bridge registered for
    the checkout holding it, looked for first and whatever the checkout
    itself now holds, since a job can delete or move its guard; else the
    checkout's own guard; None outside Brickson."""
    cwd = os.getcwd()
    for folder in folders_holding(cwd):
        copy = agent_bridge_copy(folder)
        if copy is not None:
            return copy
    root = brickson_root(cwd)
    return None if root is None else root / GUARD_RELATIVE


def names_brickson(call):
    """Whether the call runs in a Brickson checkout, by the folder it names."""
    cwd = call.get('cwd')
    return isinstance(cwd, str) and bool(cwd) and brickson_root(cwd) is not None


def codex_guard(call, session):
    """The guard for a Codex call, given session_guard(), or None for no
    opinion. The folder the hook runs in chooses it; the call's cwd, which
    the agent chooses, never does. Started outside Brickson, a call that
    runs in a checkout gets the clean copy the agent bridge keeps for that
    (outside_copy): no guard from that folder is run."""
    if session is not None:
        return session
    if names_brickson(call):
        return outside_copy(call['cwd'])
    if os.environ.get('BRICKSON_GUARD_FOR_ALL_FOLDERS'):
        return Path(os.environ['BRICKSON_GUARD_FOR_ALL_FOLDERS'])
    return None


def codex_checks(call, cwd):
    name, tool_input = call.get('tool_name'), call.get('tool_input')
    if not isinstance(name, str):
        raise Refuse('the hook call names no tool')
    if name == 'Bash':
        command = tool_input.get('command') if isinstance(tool_input, dict) else None
        if not isinstance(command, str):
            raise Refuse('the shell call has no readable command')
        return [('Bash', {'command': command}, cwd)]
    if name == 'apply_patch':
        patch = tool_input.get('command') if isinstance(tool_input, dict) else None
        if not isinstance(patch, str):
            raise Refuse('the patch could not be read')
        return [('Edit', {'file_path': path}, cwd) for path in PATCH_PATH.findall(patch)]
    if name.startswith('mcp__') or name in FILE_TOOLS:
        return [(name, tool_input if isinstance(tool_input, dict) else {}, cwd)]
    return []


def read_codex_call(raw):
    call = json.loads(raw)
    if not isinstance(call, dict):
        raise ValueError
    return call


def run_codex(raw):
    try:
        call = read_codex_call(raw)
    except ValueError:
        # Refused wherever this hook may judge: in Brickson, or with
        # BRICKSON_GUARD_FOR_ALL_FOLDERS.
        try:
            judged = session_guard() is not None
        except Refuse:
            judged = True
        if not judged and not os.environ.get('BRICKSON_GUARD_FOR_ALL_FOLDERS'):
            return 0
        print('Brickson guard adapter: the hook call could not be read, so it is refused.',
              file=sys.stderr)
        return 2
    try:
        session = session_guard()
        if session is None and not os.environ.get('BRICKSON_GUARD_FOR_ALL_FOLDERS') and \
                not names_brickson(call):
            return 0  # not Brickson: no opinion
        checks = codex_checks(call, call.get('cwd') or os.getcwd())
        if not checks:
            return 0  # a tool the guard never judges
        guard = codex_guard(call, session)
        reason = first_refusal(guard, checks) if guard is not None else None
    except Refuse as error:
        print(refused(error), file=sys.stderr)
        return 2
    if reason:
        print(json.dumps({'hookSpecificOutput': {
            'hookEventName': 'PreToolUse', 'permissionDecision': 'deny',
            'permissionDecisionReason': reason}}))
    return 0


def which_codex_guard(raw):
    """--which-guard: the guard a Codex call would get, as JSON."""
    try:
        guard = codex_guard(read_codex_call(raw), session_guard())
    except ValueError:
        print('Brickson guard adapter: the hook call could not be read, so it is refused.',
              file=sys.stderr)
        return 2
    except Refuse as error:
        print(refused(error), file=sys.stderr)
        return 2
    print(json.dumps({'guard': None if guard is None else str(guard)}))
    return 0


def main():
    if sys.argv[1:] == ['--format', 'antigravity']:
        run = run_antigravity
    elif sys.argv[1:] == ['--format', 'codex']:
        run = run_codex
    elif sys.argv[1:] == ['--format', 'codex', '--which-guard']:
        run = which_codex_guard
    else:
        print('usage: brickson_guard_adapter.py --format antigravity|codex [--which-guard]',
              file=sys.stderr)
        return 2
    try:
        raw = sys.stdin.read()
    except (OSError, UnicodeError):
        raw = ''
    try:
        return run(raw)
    except Exception as error:  # never fail open on a bug here
        message = f'Brickson guard adapter crashed ({type(error).__name__}), so the call is refused.'
        if run is run_antigravity:
            print(json.dumps({'decision': 'deny', 'reason': message}))
            return 0
        print(message, file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
