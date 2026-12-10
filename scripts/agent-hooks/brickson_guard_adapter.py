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

Antigravity: the guard is the one in the worktree that holds this file
(<worktree>/.agents/hooks/), and every call is checked.
Codex: the hook is global, so it acts only when the call's folder, or the
session's folder that Codex runs the hook in, is inside a Brickson
checkout (one with .claude/hooks/guard.py and scripts/privacy-check.py),
using that checkout's own guard. Elsewhere it says nothing. One deadline
(20 s) covers every guard run in a call, under the hook's own 30 s. BRICKSON_GUARD_FOR_ALL_FOLDERS=<guard.py> adds that guard
outside Brickson checkouts too (the tests use it); it never replaces the
guard of a Brickson checkout.

A guard against mistakes, not a sandbox, like the guard itself. Standard
library only.
"""
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

GUARD_RELATIVE = Path('.claude') / 'hooks' / 'guard.py'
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
# Tools whose text may run in a shell: a command, or input to a running one.
ANTIGRAVITY_SHELL = ('run_command', 'send_command_input')
PATCH_PATH = re.compile(r'^\*\*\* (?:Add File|Update File|Delete File|Move to): (.+?)\s*$',
                        re.MULTILINE)


class Refuse(Exception):
    """Something kept the adapter from deciding, so the call is refused."""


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
        result = subprocess.run([sys.executable or 'python3', str(guard)],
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

def antigravity_checks(call, root):
    tool = call.get('toolCall')
    if not isinstance(tool, dict) or not isinstance(tool.get('name'), str):
        raise Refuse('the hook call names no tool')
    name, args = tool['name'], tool.get('args') or {}
    if not isinstance(args, dict):
        raise Refuse('the tool call has no readable arguments')
    folders = [p for p in call.get('workspacePaths') or [] if isinstance(p, str) and p]
    explicit = args.get('Cwd') if isinstance(args.get('Cwd'), str) and args.get('Cwd') else None
    # A command with no Cwd runs in a workspace folder the hook is not told
    # (on 2026-11-08 the CLI ran one in the first of two); check it against
    # every one and refuse if any refuses. With none, this worktree.
    places = [explicit] if explicit and os.path.isdir(explicit) else \
        [p for p in dict.fromkeys(folders) if os.path.isdir(p)]
    places = places or [str(root)]
    checks = []
    if name in ANTIGRAVITY_SHELL:
        texts = [args.get('CommandLine')] if name == 'run_command' else \
            [v for v in args.values() if isinstance(v, str)]
        for text in texts:
            if isinstance(text, str) and text:
                checks += [('Bash', {'command': text}, place) for place in places]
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
        if isinstance(value, str) and value:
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
        reason = first_refusal(root / GUARD_RELATIVE, antigravity_checks(call, root))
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

def brickson_root(cwd):
    """The Brickson checkout holding cwd, or None."""
    try:
        top = subprocess.run(['git', '-C', str(cwd), 'rev-parse', '--show-toplevel'],
                             capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        top = None
    candidates = []
    if top is not None and top.returncode == 0 and top.stdout.strip():
        candidates.append(Path(top.stdout.strip()))
    candidates += [Path(cwd), *Path(cwd).parents]
    for folder in candidates:
        if (folder / GUARD_RELATIVE).is_file() and \
                (folder / 'scripts' / 'privacy-check.py').is_file():
            return folder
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


def run_codex(raw):
    try:
        call = json.loads(raw)
        if not isinstance(call, dict):
            raise ValueError
    except ValueError:
        # Codex runs hooks in the session's folder: refuse only there.
        if brickson_root(os.getcwd()) is None and \
                not os.environ.get('BRICKSON_GUARD_FOR_ALL_FOLDERS'):
            return 0
        print('Brickson guard adapter: the hook call could not be read, so it is refused.',
              file=sys.stderr)
        return 2
    try:
        cwd = call.get('cwd') or os.getcwd()
        # The call's cwd can be a command's own folder; the hook runs in
        # the session's, so either one inside Brickson brings the guard.
        root = brickson_root(cwd) or brickson_root(os.getcwd())
        if root is not None:
            guard = root / GUARD_RELATIVE
        elif os.environ.get('BRICKSON_GUARD_FOR_ALL_FOLDERS'):
            guard = Path(os.environ['BRICKSON_GUARD_FOR_ALL_FOLDERS'])
        else:
            return 0  # not Brickson: no opinion
        reason = first_refusal(guard, codex_checks(call, cwd))
    except Refuse as error:
        print(f'Brickson guard adapter: {error}, so the call is refused.', file=sys.stderr)
        return 2
    if reason:
        print(json.dumps({'hookSpecificOutput': {
            'hookEventName': 'PreToolUse', 'permissionDecision': 'deny',
            'permissionDecisionReason': reason}}))
    return 0


def main():
    if sys.argv[1:] == ['--format', 'antigravity']:
        run = run_antigravity
    elif sys.argv[1:] == ['--format', 'codex']:
        run = run_codex
    else:
        print('usage: brickson_guard_adapter.py --format antigravity|codex', file=sys.stderr)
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
