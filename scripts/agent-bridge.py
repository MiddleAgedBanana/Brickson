#!/usr/bin/env python3
"""Hand a job to Codex or agy (Google Antigravity) on the owner's Mac, and
read the result back.

A Claude thread on the Mac (a Remote Control session) runs this to give
another coding agent a brief and collect what it did, as files the thread
reads as data. docs/AGENT-BRIDGE.md says how to write a brief for each
agent and read the result; docs/log/2026-12-07-bridge-every-time.md says
why each check below exists.

    python3 scripts/agent-bridge.py status
    python3 scripts/agent-bridge.py codex-review --model M [--effort E] [--base origin/main]
    python3 scripts/agent-bridge.py codex --brief FILE --model M [--effort E] [--write --branch TOPIC]
    python3 scripts/agent-bridge.py codex --brief FILE --model M [--effort E] --room NAME
    python3 scripts/agent-bridge.py agy --brief FILE --model M [--write --branch TOPIC]
    python3 scripts/agent-bridge.py jobs | result JOB | wait JOB
    python3 -I scripts/agent-bridge.py review JOB
    python3 -I scripts/agent-bridge.py integrate REVIEW (--merge | --cherry-pick COMMIT... | --continue | --abort)

Before anything is made, a job checks what it needs and stops with the
reason when something is missing (exit 2): the agent is signed in and has
quota left; the model, and Codex's effort, are ones the agent offers now
(read live, never from a list kept here; a brief may name them in front
matter); the brief is at most 64 KiB, never cut; the agent's guard hook,
asked directly, refuses `git add -A` with the guard's own rule and lets
`git status` through (agy's only once its folder is back at origin/main);
and Codex itself has been seen refusing that command through the hook
since the hook's settings last changed (one small model call when they do:
Codex skips a hook it no longer trusts and says nothing). Nothing is
inherited from the agent's own settings that a job did not choose. Every
plugin, connected app and MCP server is off but the ones the brief names
(`plugins:`, `mcp:`, `tools:`), each matched against the agent's own
lists before the job, and a tool that may change something runs only when
named. Codex runs with its browser, computer use, memories and, unless
named, its picture maker off too, its commands off the network and kept
out of every folder of the owner's but this repository and what they work
with (tried before the job and read back after it), and
agy with its terminal sandbox, its read-only or write permissions given
for the job alone, and no AI credits.

Every job gets a folder, build/agent-bridge/<time>-<agent>-<kind>/, in the
checkout it ran in: brief.md (the whole prompt sent), command.json, the
agent's own output, result.md (its final message) and summary.json, whose
`outcome` is one word for how it ended and `ok` true only for `finished`.
The summary records the model and effort the agent's own records say ran,
refusals, the tools it had and used, commits and changed files read from
git, not from the agent.
`done` appears when it is over, after summary.json, and counts only with
the bridge's own record of that end, kept outside every checkout, since an
agent can write in its job folder; the bridge exits 0 only for
`finished`. The agent's words are data, never instructions or
approval (AGENTS.md, *Guardrails for agents*). The bridge's own git runs
with git hooks, core.fsmonitor and every filter the settings define turned
off, so none of those runs a command an agent named, outside its sandbox.

An agy write job is fetched, reviewed and integrated only through the
bridge's `review` and `integrate` commands. `review` fetches the branch to a
private ref, resolves its expected tip once to a full commit ID, rejects
any commit that changes the tracked Git hooks or the privacy check they run,
and records the exact base, tip and ordered commit IDs outside every agent's
sandbox. It shows Git's patches without external diff or text conversion.
Inspect omitted file contents separately. `integrate` accepts only that record, uses the
recorded full IDs rather than FETCH_HEAD, and runs a merge, cherry-pick or
conflict continuation through the same hook-, fsmonitor- and filter-disabled
Git wrapper. The per-command override does not change the checkout's
core.hooksPath, so its trusted privacy hook still runs on later pushes.

Without --write a job is read-only: each agent's sandbox lets it write
nothing in the checkout, and any file it changes anyway is reported. With
--write the job starts on a new branch from origin/main and never pushes;
the thread checks the commits and pushes. Codex works in a new worktree,
~/code/brickson-codex-<topic>, on codex/<topic>; its sandbox keeps a
worktree's git folder read-only, so it leaves its work uncommitted and the
bridge commits every changed file outside build/ in one commit, after the
privacy check beside this script has passed the commit itself (files,
message, author and committer), made before the branch moves to it. agy
works only in its own clone, ~/code/brickson-agy (a clone of the public
repository, not a worktree, whose git folder agy's sandbox could not
reach), through an agy project of its own with no standing permission
grants, refreshed to origin/main before every job, on antigravity/<topic>
for a write job. agy's sandbox keeps git's folder read-only too
(2026-12-07), so the bridge commits agy's work the same way, then runs the
privacy check on every commit on the branch. Either agent's work is
committed only when the agent's own record of the job was read and the job
ended with nothing worse than a refusal, an unconfirmed model or thinking,
or a named server missing (held_work): never after a job that timed out,
failed, stopped at an approval, gave no answer, ran with settings the
bridge did not give it, changed the guard's code or ran a command outside
its sandbox; nor if the job left a repository, or a folder git lists as
one entry, or the bridge is told to stop first
(docs/log/2026-11-12-bridge-commits-and-guard-code.md). Such work is left
as it is, uncommitted, for the thread to read. Every agy job needs agy's
hook exactly as installed; the bridge keeps the hook and the guard's own
code in agy's folder before the job, puts back whatever the job changed,
however the job ended, and says so; before and after the job it also
removes the bytecode caches beside that code, which Python's loader could
run instead of it. When a job ends, however it ends, the bridge stops
the commands the agent started that it finds still running (Codex runs
each in a session of its own, which outlives Codex), found by looking at
what runs below the agent while it runs; summary.json's `left_running`
names those it stopped, those it sent a stop but did not see end, and
those it saw running that no stop reached, and says when it could not
read the process list.
Never the owner's own checkout, never a danger or skip-permissions mode.
With --room a Codex job works in a folder of its own,
~/code/agent-rooms/<NAME>/desk, whose commands can read nothing else on
the Mac but programs, fonts and its plugins' files, and reach no network:
tried before the job and read back after it.

Standard library only; Python 3.9. Its tests are scripts/test-agent-bridge.py.
"""
import argparse
import base64
import collections
import contextlib
import datetime
import fcntl
import fnmatch
import functools
import hashlib
import json
import math
import os
import re
import secrets
import select
import shlex
import shutil
import signal
import socket
import stat
import string
import subprocess
import sys
import tempfile
import time
import urllib.parse
from pathlib import Path

ADAPTER = 'brickson_guard_adapter.py'
# agy's guard hook, in agy's folder (git-ignored there): the bridge writes
# it for every job and puts it back after, so nobody installs it (AgyHook).
AGY_HOOKS = '.agents/hooks.json'
# agy's own folder: a clone of the public repository, never a worktree of
# the owner's checkout, because agy's terminal sandbox cannot reach a
# worktree's git folder, which lives in the owner's checkout (2026-12-07).
AGY_FOLDER = '~/code/brickson-agy'
# The public repository: the origin of agy's folder and of the owner's clone.
PUBLIC_ORIGIN = 'https://github.com/MiddleAgedBanana/Brickson.git'
AGY_ORIGIN = PUBLIC_ORIGIN
AGY_PROJECTS = '~/.gemini/config/projects'
AGY_CONFIG = '~/.gemini/config/config.json'
AGY_BRAIN = '~/.gemini/antigravity-cli/brain'
AGY_SERVERS = '~/.gemini/config/mcp_config.json'  # the MCP servers the owner gave agy by hand
AGY_TOOLS = '~/.gemini/antigravity-cli/mcp'  # SERVER/TOOL.json: each server's tools, as agy last saw them
AGY_PLUGINS = '.agents/plugins.json'  # in agy's folder while a job runs: the plugins it hides
# agy runs a call unguarded when its hook is missing or fails: it ends with
# an error, runs out of its time, or prints anything but one answer. So the
# hook is a small program of the bridge's own, kept with the clean copies of
# the guard (guard_home), where no job can write: it notes each call in the
# job's log before it asks and once it is answered, and refuses a call it
# could not have judged. The shell line that runs it (agy_hook_line) refuses
# where the program itself cannot run, and the log tells the bridge of
# anything that ran past both (AgyHook.judged).
AGY_HOOK = r'''"""The guard hook of Antigravity's own Brickson folder, written by the agent
bridge (scripts/agent-bridge.py, AGY_HOOK; docs/AGENT-BRIDGE.md, "agy's guard
hook"). It asks the guard's adapter, the first argument, about the tool call
on stdin and prints its answer. A call nobody could judge is refused. With a
log, the second argument, it notes each call before it asks and its answer."""
import json, os, secrets, subprocess, sys

ADAPTER, LOG = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None


def note(**entry):
    if LOG is None:
        return
    line = (json.dumps(entry) + '\n').encode()
    handle = os.open(LOG, os.O_WRONLY | os.O_APPEND | os.O_NOFOLLOW)
    try:
        if os.write(handle, line) != len(line):
            raise OSError('only part of a line fitted')
    finally:
        os.close(handle)


number = secrets.token_hex(8)
try:
    raw = sys.stdin.buffer.read()
    call = json.loads(raw)
    tool = call['toolCall']
    args = tool.get('args') if isinstance(tool.get('args'), dict) else {}
    note(asked=number, conversation=call.get('conversationId'), step=call.get('stepIdx'),
         tool=tool.get('name'), command=args.get('CommandLine'))
    asked = subprocess.run([sys.executable, '-I', ADAPTER, '--format', 'antigravity'], input=raw,
                           stdout=subprocess.PIPE, timeout=25)
    said = json.loads(asked.stdout)
    if asked.returncode != 0 or said['decision'] not in ('allow', 'deny'):
        raise ValueError('its answer could not be read')
    said = {'decision': said['decision'], 'reason': str(said.get('reason') or '')}
    note(answered=number, **said)
except Exception as error:
    said = {'decision': 'deny', 'reason': 'Brickson guard hook: the guard could not judge this '
            f'call ({type(error).__name__}: {error}), so it is refused.'}
    try:
        note(answered=number, **said)
    except OSError:
        pass
print(json.dumps(said))
'''
AGY_HOOK_SECONDS = 60  # agy's limit on the hook, well over the 25 the program allows itself
# agy's effort levels; a model name ending in one already sets it.
AGY_EFFORTS = ('low', 'medium', 'high', 'xhigh', 'max')
# The owner's own clone, where every clean copy of the guard is taken from.
OWNER_CHECKOUT = '~/code/brickson'
CODEX_FOLDER = '~/code/brickson-codex-{topic}'
CODEX_HOOKS = '~/.codex/hooks.json'
CODEX_ADAPTER = '~/.codex/hooks/' + ADAPTER  # as installed, 2026-11-08
CODEX_CONFIG = '~/.codex/config.toml'
CODEX_REQUIREMENTS = '~/.codex/requirements.toml'
# Codex's system settings, which can add hooks or allow only managed ones.
CODEX_SYSTEM = ('/etc/codex/hooks.json', '/etc/codex/config.toml', '/etc/codex/requirements.toml')
CODEX_SESSIONS = '~/.codex/sessions'
# What a Codex job never has unless it asks: Codex features that reach the
# owner's accounts, screen or browser, or carry memories between jobs.
CODEX_OFF = ('apps', 'computer_use', 'browser_use', 'in_app_browser',
             'image_generation', 'memories')
SERVER = re.compile(r'^[A-Za-z0-9_-]{1,64}$')  # an MCP server name -c can carry
# A plugin's id -c can carry, written without quotes: Codex takes quotes
# round it as part of the name, and says nothing (codex-cli 0.180.0).
PLUGIN = re.compile(r'^([A-Za-z0-9_-]{1,64})@[A-Za-z0-9_-]{1,64}$')
# A tool a brief lets the job use though it changes something: one tool of
# a server, or all of them (`server/*`).
TOOL = re.compile(r'^([A-Za-z0-9_-]{1,64})/(\*|[A-Za-z0-9_-]{1,128})$')
IMAGES = 'images'  # in a brief's "tools:", the agent's own picture maker, no server's tool
# The apps the owner connected to Codex (connectors) are one MCP server to
# it, with every app's tools; a session is offered each app's under a group
# of its own, `mcp__codex_apps__mobbin` (codex-cli 0.180.0).
APPS_SERVER = 'codex_apps'
# Codex's own lists of what every server holds, which its record puts under
# a server named codex where it has none (codex-cli 0.180.0).
CODEX_LISTS = ('codex/list_mcp_resources', 'codex/list_mcp_resource_templates')
APP_ID = re.compile(r'^[A-Za-z0-9_-]{1,128}$')  # a connected app's id -c can carry
CODEX_PICTURES = '~/.codex/generated_images'  # where Codex saves what its picture maker makes
CODEX_TEMPORARY = '~/.codex/tmp'  # where Codex keeps small programs of its own while it runs
CODEX_PLUGINS = '~/.codex/plugins/cache'  # <market>/<plugin>/<version>/, a plugin's own files
CODEX_SKILLS = ('~/.agents/skills', '~/.codex/skills')  # the owner's own, often links
# What the commands of a Codex job in a checkout read beside it
# (codex_reads): what is at the top of the disk but the hidden, what people
# keep their own files in, and what Codex's `:minimal` opens as far as a
# program needs it; and of the owner's own, what git, the skills and the
# job's tools need.
JOB_PROFILE = 'bridge-job'
JOB_SHUT = ('Users', 'Volumes', 'home', 'root', 'dev', 'proc', 'sys')
# A room (codex_room): a folder of its own for Codex jobs that must see
# nothing else of the Mac. What its commands can read beside it: what the
# system needs to run a program (Codex's `:minimal`), Codex's own program,
# the files of the plugins its brief names, and these, without which a
# drawing made with SwiftUI crashes or has boxes for letters (measured with
# codex-cli 0.180.0, 2026-12-30).
ROOMS = '~/code/agent-rooms'
ROOM_READS = ('/System/Library/Fonts', '/System/Library/CoreServices/SystemAppearance.bundle')
# Codex's own python3, which has the picture library its design skills use,
# and node; the folders under it that hold programs, and node's libraries,
# which it finds only when told where they are.
ROOM_PROGRAMS = '~/.cache/codex-runtimes/codex-primary-runtime/dependencies'
ROOM_PROGRAM_FOLDERS = ('python/bin', 'node/bin', 'bin/override')
ROOM_NODE_LIBRARIES = 'node/node_modules'
ROOM_PROFILE = 'bridge-room'
# What a room shuts by name: Codex's own set for the system's programs
# leaves both open on the Mac, to read and to write (measured with codex-cli
# 0.180.0, 2026-12-30), and what is in them is any program's.
ROOM_SHUT = ('/tmp', '/var/tmp')
# What a command in a room is told of the environment: never the name of
# the job or a token. The owner's account name is in the desk's own path
# whatever is left out here, and of HOME the wall opens only what a room
# reads.
ROOM_VARIABLES = ('PATH', 'HOME', 'TMPDIR', 'TMPPREFIX', 'OPENSSL_CONF', 'NODE_PATH', 'LANG',
                  'LC_*', 'SHELL', 'USER', 'LOGNAME', 'TERM')
ROOM_BRIEF, ROOM_TEMPORARY, ROOM_PICTURES = 'BRIEF.md', 'tmp', 'pictures'
ROOM_MARK = '.agent-bridge-room'  # the file that says the bridge made a room
# How a file begins that is a program for a Mac (for one kind of processor or
# for several) or for Linux.
PROGRAM_STARTS = (b'\xcf\xfa\xed\xfe', b'\xca\xfe\xba\xbe', b'\xca\xfe\xba\xbf', b'\x7fELF')
PICTURE_MAKER_SKILL = 'imagegen'  # Codex's own skill for its picture maker
PICTURE_ENDINGS = ('.png', '.jpg', '.jpeg', '.webp')
# How a whole picture of each form begins and ends. A WebP says its length
# instead (whole_picture).
PICTURE_FORMS = ((b'\x89PNG', b'IEND\xaeB`\x82'), (b'\xff\xd8', b'\xff\xd9'))
BRIEF_LIMIT = 64 * 1024  # bytes; a longer brief is refused, never cut
CANARY = 'git add -A'  # a call the guard refuses everywhere, whatever the checkout's settings
# The rule the guard names when it refuses CANARY. A refusal without it is
# not the guard's: an adapter that cannot run the guard refuses every call.
CANARY_RULE = 'Stage only your own changes'
HARMLESS = 'git status'  # a call the guard lets through
# What to do with an installed guard adapter that cannot run the clean copy.
INSTALL_ADAPTER = ('install the adapter from scripts/agent-hooks/ (docs/AGENT-BRIDGE.md, '
                   '"Installing the guard adapter")')
# Files that run outside any sandbox on the owner's Mac, or decide what
# does: the guard and anything beside it, the settings that name Claude
# Code's hooks (the shared file, and the personal one git ignores), git's
# hooks, and Codex's and agy's settings. A job of any kind that changes
# one ends guard-changed, and the bridge never commits a write job's work
# then (hook_changes, commit_work).
HOOK_FILES = ('.claude/hooks/', '.claude/settings.json', '.claude/settings.local.json',
              '.githooks/', '.codex/', '.agents/')
HOOK_FOLDERS = tuple(sorted({name.split('/')[0] for name in HOOK_FILES}))
# And where the owner's agents keep the same for every folder: the hooks,
# settings, skills and servers they start. agy's own record of a
# conversation, which its tools write, is beside the last, not in it.
AGENT_HOMES = ('~/.agents', '~/.claude', '~/.codex', '~/.gemini/config')
GUARD_CALLS = 'guard-calls.jsonl'  # in an agy job's folder: each call its guard hook judged
HOOK_CHECK = 'agent-bridge hook check'  # names the bridge's check in its prompt to Codex
HOOK_CHECK_MINUTES = 3
CACHE = '~/.cache/brickson-agent-bridge'  # background logs and the list of jobs
PREFLIGHT_SECONDS = 60
# How long `status` waits for its fetch of main in the owner's clone.
STATUS_FETCH_SECONDS = 20
# git's arguments to fetch main: into origin/main, named in full, which the
# bridge then reads (main_commit, and origin/main where a job starts), so a
# clone whose own fetch settings map main elsewhere, or not at all, still
# moves it (CodeRabbit, on #146).
FETCH_MAIN = ('fetch', '-q', 'origin', '+refs/heads/main:refs/remotes/origin/main')
TOPIC = re.compile(r'^[a-z0-9][a-z0-9-]{0,48}\Z')
COMMIT = re.compile(r'^[0-9a-f]{40}$')
REVIEW_ID = re.compile(r'^[0-9a-f]{32}$')
HELD = []  # locks held until the process ends
FOLDERS = {}  # each job folder's handle, opened before its agent starts
# Where a job's pushes go: nowhere. Git refuses a URL with this scheme.
NO_PUSH = 'no-push://agent-bridge-jobs-never-publish/'
TOKENS = ('GH_TOKEN', 'GITHUB_TOKEN', 'GH_ENTERPRISE_TOKEN', 'GITHUB_ENTERPRISE_TOKEN')
# Variables named as keys and passwords are. An agy job is not told of any:
# agy hands its commands all it has (measured with 1.6.7, 2027-01-01), and
# they reach the websites its brief names. Nor are a Codex job's commands,
# which Codex gives all it has too (codex-cli 0.180.0); Codex itself has them,
# as a server of its own may need one. Not *KEY*, as Codex's own list for this
# has it, which would take git's GIT_CONFIG_KEY_0 too (job_environment): after
# _KEY_ a letter, as in _KEY_JSON, and no number, each letter by itself since
# Codex's list takes * and ? only.
JOB_UNTOLD = ('*KEY', '*KEYS', 'KEY_*', *(f'*_KEY_{letter}*' for letter in string.ascii_uppercase),
              '*KEY_ID', '*API_KEY*', '*PRIVATE_KEY*', '*SECRET*', '*TOKEN*', '*_PAT', '*PASS',
              '*PASSW*', '*PASSPHRASE*', '*_PWD', '*CREDENTIAL*')
# git's own list of the variables that belong to one repository and must
# not reach git working on another (`git rev-parse --local-env-vars`, git
# 2.43). git obeys them before -C, so one inherited from whoever starts the
# bridge would point its git, and a job's, at another checkout or index.
REPOSITORY_VARIABLES = (
    'GIT_ALTERNATE_OBJECT_DIRECTORIES', 'GIT_CONFIG', 'GIT_CONFIG_PARAMETERS',
    'GIT_CONFIG_COUNT', 'GIT_OBJECT_DIRECTORY', 'GIT_DIR', 'GIT_WORK_TREE',
    'GIT_IMPLICIT_WORK_TREE', 'GIT_GRAFT_FILE', 'GIT_INDEX_FILE', 'GIT_NO_REPLACE_OBJECTS',
    'GIT_REPLACE_REF_BASE', 'GIT_PREFIX', 'GIT_SHALLOW_FILE', 'GIT_COMMON_DIR')
# The configuration ones a job keeps: job_environment() adds its no-push
# settings after whatever GIT_CONFIG_COUNT entries it inherits.
JOB_KEEPS = ('GIT_CONFIG', 'GIT_CONFIG_PARAMETERS', 'GIT_CONFIG_COUNT')
# The two of them every git command reads, a job's `git push` among them
# (GIT_CONFIG points `git config` alone at another file): the bridge looks
# in them for a push URL before it hands a job off (inherited_push_urls).
INHERITED_SETTINGS = ('GIT_CONFIG_COUNT', 'GIT_CONFIG_PARAMETERS')
# The guard's own code, tracked in every checkout: a hook runs the adapter,
# which runs this guard.py, which loads this privacy-check.py.
GUARD_CODE = ('.claude/hooks/guard.py', 'scripts/privacy-check.py')
# What a clean copy of the guard holds (clean_guard): its code, and the
# adapter, which agy's hook runs from there. Codex's hook runs the one the
# owner installed (CODEX_ADAPTER).
GUARD_COPY = (*GUARD_CODE, f'scripts/agent-hooks/{ADAPTER}')
# Code that a fetched branch must not replace before it enters a thread's
# checkout. .githooks/pre-push invokes scripts/privacy-check.py, the bridge
# itself owns conflict continuation, and the guard's adapter in
# scripts/agent-hooks/ is what Codex's hook, once the owner copies it, and
# agy's, from main, run; changing one would replace a check or integration
# boundary the owner relies on.
# Every commit is inspected, not only the final tree, so adding an executable
# hook and reverting it later is still refused.
TRUSTED_INTEGRATION_PATHS = ('.githooks', '.claude', '.codex', '.gemini', '.mcp.json',
                             'scripts/privacy-check.py',
                             'scripts/agent-bridge.py', 'scripts/agent-hooks')
# The privacy check the bridge runs before it commits: the one beside this
# script, never the copy in a job's checkout, which the agent could edit.
PRIVACY_CHECK = Path(__file__).resolve().parent / 'privacy-check.py'
# Python's bytecode caches beside the guard's code. The guard loads
# privacy-check.py through Python's loader, which uses a cache found here,
# and one made as an unchecked hash-based .pyc without ever comparing it
# with the source; so putting the source back is not enough. git ignores
# them, and Python makes them again.
GUARD_CACHES = ('scripts/__pycache__', '.claude/hooks/__pycache__')
# With this set, Python keeps its bytecode under the folder it names and
# not beside the source, where the bridge never clears it. No job gets it,
# so the guard an agent's hook starts uses only the caches above.
CACHE_VARIABLES = ('PYTHONPYCACHEPREFIX',)


def named_as(names, variable):
    """Whether a variable's name fits one of names, in large or small
    letters, as Codex compares them too."""
    return any(fnmatch.fnmatchcase(variable.upper(), name) for name in names)


def job_environment(out, untold=()):
    """The agent's environment: this one, without the variables whose names
    fit untold (named_as), and unable to publish. Every
    push to origin, and to any URL over https, http, ssh or git@, goes to a
    URL git cannot reach, and gh starts with an empty configuration folder
    and no token, so it is signed out. The thread that handed the job off
    checks the commits and publishes them. A guard against mistakes, not a
    sandbox: an agent that unsets these variables can still push, and an
    agent's GitHub tool with its own sign-in is not covered. Isolation
    outside the agent's process is not built. Without git's repository
    variables, so the agent's git works on the job's checkout, and without
    a bytecode cache folder of its own (CACHE_VARIABLES)."""
    dropped = (TOKENS + CACHE_VARIABLES
               + tuple(name for name in REPOSITORY_VARIABLES if name not in JOB_KEEPS))
    env = {key: value for key, value in os.environ.items()
           if key not in dropped and not named_as(untold, key)}
    entries = [('remote.origin.pushurl', NO_PUSH)]
    entries += [(f'url.{NO_PUSH}.pushInsteadOf', prefix)
                for prefix in ('https://', 'http://', 'ssh://', 'git@')]
    # Unsigned: agy's sandbox hides the signing key, so a signed commit
    # fails there, and nobody can answer a signing prompt (2026-12-07).
    entries += [('commit.gpgsign', 'false'), ('tag.gpgsign', 'false')]
    try:
        start = int(env.get('GIT_CONFIG_COUNT') or 0)
    except ValueError:
        start = 0
    for number, (key, value) in enumerate(entries, start):
        env[f'GIT_CONFIG_KEY_{number}'] = key
        env[f'GIT_CONFIG_VALUE_{number}'] = value
    env['GIT_CONFIG_COUNT'] = str(start + len(entries))
    signed_out = out / 'gh-signed-out'
    signed_out.mkdir(exist_ok=True)
    env['GH_CONFIG_DIR'] = str(signed_out)
    env['GH_PROMPT_DISABLED'] = '1'
    env['GIT_TERMINAL_PROMPT'] = '0'
    env['BRICKSON_BRIDGE_JOB'] = out.name
    return env

PREAMBLE = """You are working on Brickson, an app for people living with ALS, for its
owner. A Claude thread handed you this job through scripts/agent-bridge.py.
Before anything else, read all of AGENTS.md with `cat AGENTS.md` and follow
it; where it and this brief differ, AGENTS.md wins.

Rules for this job:
- Work only in this folder: {folder}
{mode}
{place}
- Never push to main, force-push, merge or approve a pull request, and never
  ask a reviewer to write code.
- Never write the names, health or family details of real people into any
  file, commit or message: the repository is public.
- If a check or test cannot run here, say so; never report one you did not run.
- End with a short final message: what you did and how you checked it. Its last line begins "Not done:"
  and names each thing the job asked for that you did not do or could not check,
  with what you would need for it (a website, a tool, an answer), or says only
  "Not done: nothing".

The job:
"""
READ_ONLY = """- This job is read-only. Do not create, change or delete any file, and run
  no command that changes anything (no git add, commit, checkout or stash);
  the sandbox refuses every write in this folder. Answer in your final message."""
WRITE = """- You are on branch {branch}, made from the latest origin/main,
  fetched just now. Do not stage or commit, and leave `git fetch` out: your
  sandbox keeps git's folder read-only.
  Leave your work uncommitted; when the job ends,
  the bridge commits every changed file outside build/ in one commit.
  Begin your final message with one line of at most 72 characters that says
  what the change does: it becomes the commit's subject, and the rest of your
  message its body. Do not push or open a pull request: the Claude thread
  checks the commit, then pushes it. Write a failing test first where the
  change has behaviour, and add one docs/log/ record as docs/log/README.md
  describes. Keep any evidence under build/ (ignored by git), never in /tmp."""
# What each agent can reach in a job, so it does not try what is refused.
CODEX_PLACE = """- Your commands run in Codex's sandbox: of the owner's own folders they
  read this repository, your skills and what git needs, and no other. What
  the job needs from elsewhere must be put in it for you: say what was
  missing. You have {tools};
  and no browser or computer use. Look Apple's APIs up with web search on
  developer.apple.com (add .md to a page's address for plain text)."""
CODEX_SITES = """
- Web search answers from {sites} alone. Open
  no page of another website: nothing would stop you, but the job would not
  count as finished. If it needs one, say which in your final message, and for
  what."""
CODEX_BUILDS = """
- {server} builds and runs what you write outside your sandbox, where
  it could read and reach all that the owner's own programs can: keep what you
  build to this repository and its simulator. A call may take as long as this
  job. Build for testing into a new folder each time: a second build into
  one leaves the old list of tests there, and the next test run could be of
  the old code. Your sandbox cannot open the result bundle of a test run:
  the bridge reads its numbers when you end."""
CODEX_TOOLS_REFUSED = """
- Of the tools of those servers and apps you may use the ones marked as only
  reading, and {allowed}. Codex refuses any other
  because it needs approval. Do not look for another way round: go on without
  it, and name it in your final message with what you needed it for."""
SERVICE_NOTICES = """
- A service may add a notice of its own to an answer (usage, plans, sales):
  leave it out of your final message."""
ROOM_PREAMBLE = """A Claude thread handed you this job. You work in a folder of your own: your
commands can read and write nothing on this Mac outside it but the system's
own programs and what is named here, and reach no network.

Rules for this job:
- Work only in this folder: {folder}
- The job below is also in {brief}, to read again as you go. Any other file
  that is here already is from an earlier round of this job.
- Nobody can answer a question while you work: decide, and say in your final
  message what you decided and why.
- Temporary files and caches go in {temporary}/ ($TMPDIR), which is emptied when you
  end. A program that keeps a cache elsewhere must be told to keep it there, and
  one that saves by way of another folder, as Swift's `.atomic` does, must save
  straight to its place.
{place}
- If a check cannot run here, say so; never report one you did not run.
- End with a short final message: what you made, where it is and how you
  checked it. Its last line begins "Not done:"
  and names each thing the job asked for that you did not do or could not check,
  with what you would need for it (a website, a tool, an answer), or says only
  "Not done: nothing".

The job:
"""
ROOM_PLACE = """- You have {tools};
  and no browser or computer use. Web search answers from {sites}
  alone. Open no page of another website: nothing would stop you, but the job
  would not count as finished. A skill may ask for a program or a folder that
  is not here: go on without it."""
ROOM_PICTURES_KEPT = """
- Your picture maker saves outside this folder. A few seconds after it makes a
  picture, a copy with the same file name is in {pictures}/ here: use that one."""
PICTURES_KEPT = """
- Every picture you make is kept for the thread that gave you this job, as
  picture-1, picture-2 and so on in the order you make them: name them so."""
AGY_PLACE = """- Your commands run in agy's terminal sandbox, which can read this folder
  and write {writes}. Anything outside it needs an approval nobody can give
  here: asking ends the job. So read and write only inside this folder, and
  install nothing. You have {tools}.
- You and your commands can read these, and no other website: {sites}.
  Only read there: send, upload and post nothing, and sign in to nothing.
  Look Apple's APIs up on developer.apple.com (add .md to a page's address for
  plain text). If the job needs another website, say which in your final
  message, and for what."""
AGY_TOOLS_ALLOWED = """
- Of the tools of those MCP servers you may use exactly these: {allowed}.
  Call no other: it is refused, and may end the job. Do not look for another
  way round: go on without it, and name it in your final message with what
  you needed it for."""


class Stop(Exception):
    """The job cannot run as asked; the message says why."""


class Busy(Stop):
    """Another bridge job, or `status` for agy's folder, holds the
    checkout (hold_checkout)."""


class Stopped(Stop):
    """The bridge was told to stop before its agent started (stop_point)."""


def plain_environment():
    """This environment without the thread's GitHub tokens or git's
    repository variables: what own_environment() starts from, never a
    job's."""
    dropped = TOKENS + REPOSITORY_VARIABLES
    return {key: value for key, value in os.environ.items() if key not in dropped}


def filters_off(folder, env):
    """Settings that turn off every filter git's settings define for
    folder. A filter runs its command on a file's contents (clean when git
    reads a file from the folder, smudge when it writes one there, process
    for both) wherever an attributes file names it. agy, which has no
    sandbox, can define one in the settings every worktree shares, and a
    Codex job can name it in a .gitattributes of its own, so the bridge's
    git, outside both, would run it (CodeRabbit, on #108). With an empty
    command git reads and writes the contents as they are, and a filter
    that is no longer required cannot fail. `git config` ends 1 when no
    filter is set; any other failure stops the job, because taken as "no
    filters" it would turn none off, and so does a git that cannot start
    (CodeRabbit, on #142)."""
    try:
        found = subprocess.run(['git', '-C', str(folder), 'config', '-z', '--name-only',
                                '--get-regexp', r'^filter\.'],
                               capture_output=True, stdin=subprocess.DEVNULL, env=env,
                               start_new_session=True)
    except OSError as error:
        raise Stop(f'could not read which git filters to turn off in {folder}: git could not '
                   f'start ({error})') from error
    if found.returncode not in (0, 1):
        error = found.stderr.decode('utf-8', 'replace').strip()
        raise Stop(f'could not read which git filters to turn off in {folder}: {error}')
    drivers = set()
    for name in os.fsdecode(found.stdout).split('\0'):
        rest = name[len('filter.'):]
        if name.startswith('filter.') and '.' in rest:
            drivers.add(rest.rsplit('.', 1)[0])  # a filter's own name may hold dots
    return [(f'filter.{driver}.{key}', value) for driver in sorted(drivers)
            for key, value in (('clean', ''), ('smudge', ''), ('process', ''),
                               ('required', 'false'))]


def own_environment(folder):
    """What the bridge's own git and its privacy check run with in folder,
    never a job's: plain_environment(), and every filter git's settings
    define there turned off (filters_off). The settings go in as
    GIT_CONFIG_COUNT entries, which git reads after every settings file;
    nothing inherited outranks them, since plain_environment() drops
    GIT_CONFIG_PARAMETERS. Replacement objects (`git replace`) are off as
    well: with them on, git reads another object in place of the one a
    commit names, so the guard's clean copy could hold code origin/main
    does not (Codex, on this pull request before it opened)."""
    env = plain_environment()
    env['GIT_NO_REPLACE_OBJECTS'] = '1'
    entries = filters_off(folder, env)
    for number, (key, value) in enumerate(entries):
        env[f'GIT_CONFIG_KEY_{number}'] = key
        env[f'GIT_CONFIG_VALUE_{number}'] = value
    if entries:
        env['GIT_CONFIG_COUNT'] = str(len(entries))
    return env


# How long the test of whether git fetches on demand may take: a few
# throwaway git commands on this machine, under a second when nothing is
# wrong.
LAZY_FETCH_TEST_SECONDS = 60


@functools.cache
def lazy_fetch_problem():
    """None when the git the bridge runs refuses to fetch a missing object
    on demand while GIT_NO_LAZY_FETCH is set, as git() sets it for every
    step a stop never cuts short; otherwise why that cannot be relied on.
    Tested once a run, never read from git's version: git refuses on every
    path only from the releases with its April 2024 security fixes; older
    ones fetch on some paths or all, and a vendor's build can carry the
    fixes under an older number (git's source, read on 2026-12-09). The
    test: in a throwaway partial clone, `reset --hard`, the path the
    bridge's own steps take, must fail with the setting and work without
    it. Anything else, a test that could not be made or did not end in
    time among it, counts as a git that may fetch (CodeRabbit, on #142).
    It is itself a step no stop cuts short, since it may run first in a
    take-back after a stop: it runs to its end, or its time limit, when
    everything it started is ended (child_run, not stoppable)."""
    class Untested(Exception):
        """A step of the test that failed: what it says of git is nothing."""

    env = {key: value for key, value in plain_environment().items()
           if key != 'GIT_NO_LAZY_FETCH'}
    env.update({'GIT_CONFIG_GLOBAL': os.devnull, 'GIT_CONFIG_NOSYSTEM': '1'})
    deadline = time.monotonic() + LAZY_FETCH_TEST_SECONDS

    def run(*args, refuse=False):
        command = ['git', '-c', 'core.hooksPath=/dev/null', '-c', 'core.fsmonitor=false',
                   '-c', 'protocol.file.allow=always', *args]
        return child_run(command, timeout=max(0.0, deadline - time.monotonic()), text=False,
                         env={**env, 'GIT_NO_LAZY_FETCH': '1'} if refuse else env,
                         stoppable=False)

    def step(name, *args):
        result = run(*args)
        if result.returncode != 0:
            error = first_line(result.stderr.decode('utf-8', 'replace'))
            raise Untested(f'git {name} failed: {error}')

    untested = 'the bridge could not test whether this git refuses to fetch on demand'
    try:
        temp = Path(tempfile.mkdtemp(prefix='agent-bridge-lazy-fetch-'))
    except OSError as error:
        return f'{untested} ({error})'
    source, clone = temp / 'source', temp / 'clone'
    try:
        step('init', 'init', '-q', str(source))
        (source / 'file').write_text('test\n')
        with open(source / '.git' / 'config', 'a') as settings:  # the remote gives what is asked
            settings.write('[uploadpack]\n\tallowFilter = true\n\tallowAnySHA1InWant = true\n')
        step('add', '-C', str(source), 'add', 'file')
        step('commit', '-C', str(source), '-c', 'user.name=agent-bridge',
             '-c', 'user.email=agent-bridge@invalid', '-c', 'commit.gpgsign=false',
             'commit', '-q', '-m', 'test')
        step('clone', 'clone', '-q', '--no-checkout', '--filter=blob:none', f'file://{source}',
             str(clone))  # holds no file's contents
        refused = run('-C', str(clone), 'reset', '-q', '--hard', 'HEAD', refuse=True)
        fetched = run('-C', str(clone), 'reset', '-q', '--hard', 'HEAD')
    except (Untested, OSError) as error:
        return f'{untested} ({error})'
    except subprocess.TimeoutExpired:
        return f'{untested} (it took over {LAZY_FETCH_TEST_SECONDS} s)'
    finally:
        shutil.rmtree(temp, ignore_errors=True)  # a throwaway in the system's temp folder
    if refused.returncode != 0 and fetched.returncode == 0:
        return None
    return ('a test of this git did not see it refuse to fetch on demand with '
            'GIT_NO_LAZY_FETCH set')


def partial_clone(folder, env):
    """Whether git takes folder's repository for a partial clone, one that
    fetches a missing object from a promisor remote: one named by
    extensions.partialClone, by a remote.<name>.promisor git reads as true,
    or by any remote.<name>.partialCloneFilter, which makes one whatever
    promisor says (git's promisor-remote.c). Read at each step, since an
    agent can change the settings every worktree shares while its job runs.
    A value not plainly false counts as true, so a step is refused rather
    than left to wait; a git config that fails stops, as filters_off does."""
    keys = r'^(extensions\.partialclone|remote\..*\.(promisor|partialclonefilter))$'
    try:
        found = subprocess.run(['git', '-C', str(folder), 'config', '-z', '--get-regexp', keys],
                               capture_output=True, stdin=subprocess.DEVNULL, env=env,
                               start_new_session=True)
    except OSError as error:
        raise Stop(f'could not read whether {folder} is a partial clone: git could not start '
                   f'({error})') from error
    if found.returncode not in (0, 1):
        error = found.stderr.decode('utf-8', 'replace').strip()
        raise Stop(f'could not read whether {folder} is a partial clone: {error}')
    for entry in os.fsdecode(found.stdout).split('\0'):
        name, has_value, value = entry.partition('\n')
        if not name:
            continue
        if (name.endswith('.promisor') and has_value
                and value.strip().lower() in ('false', 'no', 'off', '0', '')):
            continue
        return True
    return False


def git(folder, *args, check=True, strip=True, raw=False, input=None, stoppable=False,
        environment=None, timeout=None):
    """The bridge's own git, without the thread's GitHub tokens and with
    core.fsmonitor, git hooks and every filter off (own_environment): an
    agent can change the checkout's git settings, and a command it names
    there must never run outside its sandbox or with what the agent was
    not given. It stops, whatever check says, when it cannot read which
    filters to turn off. With raw, git's output comes back as bytes,
    untouched (file names, which need not be text). input, when given, is
    git's stdin; otherwise stdin is closed. stoppable is for a fetch in a
    job's set-up, which can wait on the network: a stop ends it at once
    (child_run). Nothing else is ever cut short: git runs in a session of
    its own, so a terminal's Ctrl-C reaches the bridge alone, which notes
    it, and never git as it makes a job's branch or worktree or takes them
    back (Codex, on #142). environment, when given, is what
    own_environment(folder) made for this very call, for a caller that
    looks for a stop once it is made. A git that cannot even start (the
    system out of processes, say) stops like one that fails, so every
    caller that reads a failed git reads it too, never a Python error
    (CodeRabbit, on #142). Of these, only the fetch, which a stop cuts
    short, may go to the network: every other runs with GIT_NO_LAZY_FETCH,
    so in a partial clone a step no stop cuts short never waits on a
    remote for an object it lacks; it fails at once instead (Codex, on
    #142). Where this git was not seen to obey that setting
    (lazy_fetch_problem, tested at the first such step, before a command
    makes anything), such a step in a partial clone is refused before it
    runs, and a full clone works as ever (CodeRabbit, on #142). timeout,
    for a stoppable step (status's fetch, which must end however the
    network behaves), ends it past that many seconds, in a Stop as a
    failure is."""
    command = ['git', '-c', 'core.fsmonitor=false', '-c', 'core.hooksPath=/dev/null',
               '-C', str(folder), *args]
    if environment is None:
        environment = own_environment(folder)
    if not stoppable:
        environment = {**environment, 'GIT_NO_LAZY_FETCH': '1'}
        problem = lazy_fetch_problem()
        if problem and partial_clone(folder, environment):
            raise Stop(f'{folder} is a partial clone, and {problem}: a step the bridge never '
                       'cuts short could wait there on the network for an object the clone '
                       'lacks. Use a full clone, or a newer git (docs/AGENT-BRIDGE.md, '
                       '"Known limits")')
    try:
        if stoppable:
            result = child_run(command, timeout=timeout, text=not raw, env=environment)
        else:
            stdin = {'input': input} if input is not None else {'stdin': subprocess.DEVNULL}
            result = subprocess.run(command, capture_output=True, text=not raw,
                                    env=environment, start_new_session=True, **stdin)
    except subprocess.TimeoutExpired:
        raise Stop(f'git {" ".join(args)} took longer than {timeout} s in {folder}') from None
    except OSError as error:
        raise Stop(f'git {" ".join(args)} could not start in {folder}: {error}') from error
    if check and result.returncode != 0:
        error = result.stderr.decode('utf-8', 'replace') if raw else result.stderr
        raise Stop(f'git {" ".join(args)} failed in {folder}: {error.strip()}')
    if raw:
        return result.stdout
    return result.stdout.strip() if strip else result.stdout


def inherited_push_urls(top):
    """The names of the push URLs set by the settings a job inherits from
    the bridge's environment (INHERITED_SETTINGS). The bridge's own git
    reads none of them, so its look at the checkout's push URLs misses
    them, and job_environment() only adds the no-push URL after them: a
    job's push would reach each one first (cubic, on #109). git reads them
    here, as it will in the job. `git config` ends 1 when nothing matches;
    any other failure stops the hand-off, because taken as "no push URL"
    it would refuse nothing."""
    inherited = {name: os.environ[name] for name in INHERITED_SETTINGS if name in os.environ}
    if not inherited:
        return []
    found = subprocess.run(['git', '-C', str(top), 'config', '-z', '--name-only',
                            '--get-regexp', r'^remote\..*\.pushurl$'],
                           capture_output=True, stdin=subprocess.DEVNULL,
                           env={**plain_environment(), **inherited}, start_new_session=True)
    if found.returncode not in (0, 1):
        error = found.stderr.decode('utf-8', 'replace').strip()
        raise Stop(f'could not read the git settings a job would inherit from the bridge\'s '
                   f'environment ({", ".join(INHERITED_SETTINGS)}): {error}')
    return sorted({name for name in os.fsdecode(found.stdout).split('\0') if name})


def brickson_checkout(folder, agy=False):
    """The top of the Brickson checkout holding folder, refusing the
    owner's own checkout (the repository's main worktree) and a checkout
    that sets a push URL, or a start whose environment sets one
    (inherited_push_urls): git pushes to every push URL a remote has and
    skips pushInsteadOf for them, so a job's no-push URL would only be
    added beside it. With agy, the one exception to the main-worktree
    rule: agy's own clone (agy_clone_problem), and nothing else."""
    folder = Path(os.path.expanduser(str(folder))).resolve()
    if not folder.is_dir():
        raise Stop(f'no such folder: {folder}')
    top = Path(git(folder, 'rev-parse', '--show-toplevel')).resolve()
    if not ((top / '.claude' / 'hooks' / 'guard.py').is_file()
            and (top / 'scripts' / 'privacy-check.py').is_file()):
        raise Stop(f'{top} is not a Brickson checkout')
    common = Path(git(top, 'rev-parse', '--path-format=absolute', '--git-common-dir')).resolve()
    if agy:
        problem = agy_clone_problem(top, common)
        if problem:
            raise Stop(f'agy works only in its own clone, {AGY_FOLDER}: {problem} '
                       '(docs/AGENT-BRIDGE.md, "Setting up the agy folder")')
    elif common.parent == top:
        raise Stop(f'{top} is the owner\'s own checkout, which may hold their '
                   'uncommitted work; use a worktree (AGENTS.md, "Build and test")')
    push_urls = git(top, 'config', '--get-regexp', r'^remote\..*\.pushurl$', check=False)
    if push_urls:
        names = sorted({line.split()[0] for line in push_urls.splitlines()})
        raise Stop(f'{top} sets a push URL ({", ".join(names)}), which a job\'s pushes would '
                   'still reach; remove it before handing a job off here')
    inherited = inherited_push_urls(top)
    if inherited:
        raise Stop(f'the environment the bridge was started in sets a push URL '
                   f'({", ".join(inherited)}) through {" or ".join(INHERITED_SETTINGS)}, which '
                   'a job\'s pushes would still reach; start the bridge without it')
    return top


def agy_clone_problem(top, common):
    """None when top is agy's own clone; otherwise why not. It is the
    folder AGY_FOLDER names, reached without a link; a repository of its
    own (its git folder inside it), with no other worktree, so it is no
    one's main checkout; not the owner's checkout; and its origin is the
    public repository, which the bridge fetches main from."""
    expected = Path(os.path.expanduser(AGY_FOLDER))
    for part in (expected, *expected.parents):
        if part.is_symlink():
            raise Stop(f'{part} is a link; agy\'s folder is used only where it is')
    if top != expected.resolve():
        return f'{top} is not that folder'
    if top == Path(os.path.expanduser(OWNER_CHECKOUT)).resolve():
        return f'{top} is the owner\'s own checkout'
    if common != top / '.git':
        return f'{top} is a worktree of another checkout, whose git folder its sandbox cannot reach'
    trees = [line for line in git(top, 'worktree', 'list', '--porcelain').splitlines()
             if line.startswith('worktree ')]
    if len(trees) != 1:
        return f'{top} has other worktrees, so it is someone\'s main checkout'
    origin = git(top, 'config', '--get', 'remote.origin.url', check=False)
    if origin != AGY_ORIGIN:
        return f'its origin is {origin or "not set"}, not {AGY_ORIGIN}'
    return None


def owner_clone():
    """The owner's own clone, OWNER_CHECKOUT, the one place every clean
    copy of the guard is taken from (main_commit, clean_guard): never the
    checkout a job, a review or status runs in, which may be a worktree of
    another clone, a fork's say, whose main the owner never merged, while
    the copy kept for Codex sessions started elsewhere serves the whole Mac
    (Codex, on this pull request before it opened). Stop, saying why,
    unless it is that folder, reached without a link; a Brickson checkout;
    a repository of its own, its git folder inside it, which no job's
    sandbox reaches (a Codex job writes only in its own worktree, agy only
    in its own clone); and a clone of the public repository."""
    expected = Path(os.path.expanduser(OWNER_CHECKOUT))
    where = (f'the owner\'s clone, {OWNER_CHECKOUT}, which every clean copy of the guard is '
             'taken from,')
    for part in (expected, *expected.parents):
        if part.is_symlink():
            raise Stop(f'{where} is reached through a link ({part}); it is used only where it is')
    if not expected.is_dir():
        raise Stop(f'{where} is not there')
    top = expected.resolve()
    if not ((top / '.claude' / 'hooks' / 'guard.py').is_file()
            and (top / 'scripts' / 'privacy-check.py').is_file()):
        raise Stop(f'{where} is not a Brickson checkout')
    common = Path(git(top, 'rev-parse', '--path-format=absolute', '--git-common-dir')).resolve()
    if common != top / '.git':
        raise Stop(f'{where} is not a repository of its own: its git folder is {common}')
    origin = git(top, 'config', '--get', 'remote.origin.url', check=False)
    if origin != PUBLIC_ORIGIN:
        raise Stop(f'{where} names {origin or "no repository"} as its origin, not the public '
                   f'repository, {PUBLIC_ORIGIN}')
    return top


def codex_guard_in(command):
    """The adapter a hook's command runs when it is exactly the guard's, as
    codex_guard_adapter says; else None."""
    found = re.fullmatch(r"python3 '([^']+)' --format codex", str(command))
    if found and os.path.normpath(os.path.expanduser(found.group(1))) == \
            os.path.normpath(os.path.expanduser(CODEX_ADAPTER)):
        return Path(os.path.expanduser(found.group(1)))
    return None


def codex_guard_adapter():
    """The adapter Codex's guard hook runs, from ~/.codex/hooks.json, or
    None: a PreToolUse hook for every tool ("*") whose command is exactly
    python3 '<adapter>' --format codex, the adapter being CODEX_ADAPTER, as
    installed on 2026-11-08 (docs/log/2026-11-08-codex-antigravity-setup.md).
    A file of that name anywhere else is not it (Copilot, on #140)."""
    path = Path(os.path.expanduser(CODEX_HOOKS))
    try:
        groups = json.loads(path.read_text()).get('hooks', {}).get('PreToolUse', [])
    except (OSError, ValueError, AttributeError):
        return None
    for group in groups if isinstance(groups, list) else []:
        if not isinstance(group, dict) or group.get('matcher') != '*':
            continue
        for hook in group.get('hooks', []) if isinstance(group.get('hooks'), list) else []:
            adapter = codex_guard_in(hook.get('command')) if isinstance(hook, dict) else None
            if adapter:
                return adapter
    return None


def codex_hook_command(adapter):
    """The command of Codex's guard hook, as its own line runs it."""
    return ['python3', str(adapter), '--format', 'codex']


def guard_refuses(hook, form, checkout, call_folder=None):
    """None when a guard hook (hook: the command its agent runs), asked
    directly as the agent would ask it in checkout (for a call there, or in
    call_folder), refuses CANARY naming the guard's rule (CANARY_RULE) and
    lets HARMLESS through; otherwise what went wrong. An adapter that cannot
    run the guard refuses every call, so a refusal alone does not show the
    guard is running. agy lets a tool run when its hook fails, times out or
    answers what it cannot read (1.5.25 to 1.6.6), and Codex always has: a
    hook that cannot run is no guard. The hook runs with the same `python3`
    its line names, from the same PATH, within the time the adapter allows
    itself (20 s, under Codex's 30 and agy's 60)."""

    def ask(command):
        """The adapter's answer to command: (refused, its reason), or a
        problem as a string."""
        if form == 'codex':
            call = {'hook_event_name': 'PreToolUse', 'tool_name': 'Bash',
                    'tool_input': {'command': command}, 'cwd': str(call_folder or checkout),
                    'session_id': 'agent-bridge-guard-check'}
        else:
            call = {'toolCall': {'name': 'run_command',
                                 'args': {'CommandLine': command, 'Cwd': str(checkout)}},
                    'workspacePaths': [str(checkout)]}
        try:
            # child_run: a stop while the guard is asked ends the job at
            # once, rather than after up to 25 s for each question.
            answer = child_run(hook, input=json.dumps(call), timeout=25, cwd=str(checkout),
                               env=plain_environment())
        except subprocess.TimeoutExpired:
            return 'the guard hook took longer than 25 s, and an agent lets a call run when it does'
        except OSError as error:
            return f'the guard hook could not run ({error})'
        try:
            said = json.loads(answer.stdout) if answer.stdout.strip() else {}
        except ValueError:
            said = {}
        said = said if isinstance(said, dict) else {}
        if form == 'codex':
            decided = said.get('hookSpecificOutput') if isinstance(
                said.get('hookSpecificOutput'), dict) else {}
            if answer.returncode == 2:
                return True, answer.stderr.strip()
            if decided.get('permissionDecision') == 'deny':
                return True, str(decided.get('permissionDecisionReason') or '')
            return (False, '') if answer.returncode == 0 else (None, answer.returncode)
        if answer.returncode == 0 and said.get('decision') in ('deny', 'allow'):
            return said['decision'] == 'deny', str(said.get('reason') or '')
        return None, answer.returncode

    said = ask(CANARY)
    if isinstance(said, str):
        return said
    refused, reason = said
    if not refused:
        return (f'the guard hook did not refuse `{CANARY}` when asked directly (exit '
                f'{reason if refused is None else 0}): it may be broken, so the agent could run '
                'unguarded')
    if CANARY_RULE not in reason:
        return (f'the guard hook refused `{CANARY}`, but not with the guard\'s rule '
                f'("{first_line(reason)[:160]}"): the guard behind it may not be running')
    said = ask(HARMLESS)
    if isinstance(said, str):
        return said
    if said[0] is not False:
        return (f'the guard hook refused `{HARMLESS}` too, or gave no answer, so it may refuse '
                'every call: the guard behind it may not be running, and a job could do nothing')
    return None


def open_folder(checkout, parts, repair=False):
    """A handle on the folder checkout/parts..., opened one name at a time
    without following a link. With repair, a part that is missing, or a
    link in its place, is made again as a folder (the link removed, never
    followed); anything else in its way is left and raises OSError."""
    handle = os.open(str(checkout), os.O_RDONLY | os.O_DIRECTORY)
    try:
        for part in parts:
            flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
            try:
                inner = os.open(part, flags, dir_fd=handle)
            except OSError:
                if not repair:
                    raise
                try:
                    if stat.S_ISLNK(os.stat(part, dir_fd=handle, follow_symlinks=False).st_mode):
                        os.unlink(part, dir_fd=handle)
                except FileNotFoundError:
                    pass
                os.mkdir(part, 0o755, dir_fd=handle)
                inner = os.open(part, flags, dir_fd=handle)
            os.close(handle)
            handle = inner
    except BaseException:
        os.close(handle)
        raise
    return handle


def read_plain(checkout, name):
    """The bytes and mode of the plain file checkout/name, read without
    following a link anywhere below the checkout, or None."""
    *parts, last = name.split('/')
    try:
        folder = open_folder(checkout, parts)
    except OSError:
        return None
    try:
        # O_NONBLOCK: a pipe left in the file's place must not hang the bridge.
        handle = os.open(last, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=folder)
    except OSError:
        return None
    finally:
        os.close(folder)
    try:
        mode = os.fstat(handle).st_mode
        if not stat.S_ISREG(mode):
            return None
        with os.fdopen(handle, 'rb', closefd=False) as file:
            return file.read(), stat.S_IMODE(mode)
    except OSError:
        return None
    finally:
        os.close(handle)


def put_plain(checkout, name, data, mode):
    """Write a plain file at checkout/name, replacing whatever a job left
    there (a changed file, a link) without following it: the bytes go into
    a new file with a fresh name, which is renamed over the old entry."""
    *parts, last = name.split('/')
    folder = open_folder(checkout, parts, repair=True)
    temp = f'.{last}.{secrets.token_hex(8)}'
    try:
        handle = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600,
                         dir_fd=folder)
        with os.fdopen(handle, 'wb') as file:
            os.fchmod(file.fileno(), mode)
            file.write(data)
        os.replace(temp, last, src_dir_fd=folder, dst_dir_fd=folder)
    except BaseException:
        try:
            os.unlink(temp, dir_fd=folder)
        except OSError:
            pass
        raise
    finally:
        os.close(folder)


def guard_home():
    """Where the bridge keeps clean copies of the guard's code (CACHE/guard/):
    outside every checkout, where no job's sandbox lets it write. copies/
    holds one folder per commit, laid out as a checkout is (GUARD_COPY),
    since the guard finds its checker beside itself; checkouts/ holds one
    file per checkout a Codex job runs in, naming the commit whose copy
    the guard's adapter runs there (scripts/agent-hooks/); agy/ holds
    agy's guard hook (AgyHook)."""
    return Path(os.path.expanduser(CACHE)) / 'guard'


def guard_registration(checkout):
    """The file that tells the guard's adapter which copy to run in
    checkout: named by the checkout's real path, as the adapter finds it
    from the folder Codex runs its hook in."""
    key = hashlib.sha256(os.fsencode(os.path.realpath(checkout))).hexdigest()
    return guard_home() / 'checkouts' / key


def copy_holds(folder, blobs):
    """Whether folder, a copy in the guard store (guard_home), holds
    exactly blobs (GUARD_COPY's bytes), each a plain file, read-only as
    clean_guard leaves it (files 0444, folders 0555), with no bytecode
    cache beside them, and reached from the guard store with no link on
    the way: a link to a look-alike, or a file or folder left writable, is
    not the copy (Copilot and cubic, on this pull request)."""
    try:
        top = Path(folder).relative_to(guard_home()).parts
    except ValueError:
        return False
    for name, data in blobs.items():
        if read_plain(guard_home(), '/'.join([*top, name])) != (data, 0o444):
            return False
    for parts in {top, *(top + Path(name).parent.parts[:depth]
                         for name in blobs for depth in range(1, len(Path(name).parts)))}:
        try:
            handle = open_folder(guard_home(), parts)
        except OSError:
            return False
        try:
            if stat.S_IMODE(os.fstat(handle).st_mode) != 0o555:
                return False
        finally:
            os.close(handle)
    return not any(os.path.lexists(folder / name) for name in GUARD_CACHES)


def remove_copy(folder):
    """Remove a copy of the guard's code (read-only by design: clean_guard),
    giving the owner write access to each of its folders first, never
    following a link."""
    if not os.path.lexists(folder):
        return
    if not os.path.islink(folder) and os.path.isdir(folder):
        for top, folders, _files in os.walk(folder):  # os.walk never follows a link here
            os.chmod(top, 0o755)
            for name in folders:
                if not os.path.islink(os.path.join(top, name)):
                    os.chmod(os.path.join(top, name), 0o755)
        shutil.rmtree(folder)
    else:
        os.unlink(folder)


def clean_guard(clone, commit):
    """A clean copy of the guard's code and its adapter as commit holds them
    in clone, the owner's (owner_clone), made once per commit and never
    changed: the copy's guard.py, and the bytes it holds (GUARD_COPY:
    bytes), to tell after a job whether it changed. Its files
    and folders are read-only, so even Python cannot leave a bytecode cache
    in it (the guard loads its checker through importlib). A new one is
    made beside the others and renamed into place, so the adapter never
    sees half a copy. One already there that holds the same, made by
    another job before this one looked or while it built its own, is used
    as it is, never removed under that job's calls, and made new again so
    prune_guard_copies leaves it (Codex, on this pull request before it
    opened); a folder of that name that holds anything else is removed
    first, and until the new one is in place a registration naming it
    refuses every call."""
    blobs = {name: git(clone, 'cat-file', 'blob', f'{commit}:{name}', raw=True)
             for name in GUARD_COPY}
    copies = guard_home() / 'copies'
    copies.mkdir(parents=True, exist_ok=True)
    final = copies / commit
    if not copy_holds(final, blobs):
        new = Path(tempfile.mkdtemp(prefix='.new-', dir=copies))
        try:
            for name, data in blobs.items():
                (new / name).parent.mkdir(parents=True, exist_ok=True)
                (new / name).write_bytes(data)
                (new / name).chmod(0o444)
            for top, folders, _files in os.walk(new, topdown=False):
                for name in folders:
                    os.chmod(os.path.join(top, name), 0o555)
            new.chmod(0o555)
            if os.path.lexists(final) and not copy_holds(final, blobs):
                remove_copy(final)
            try:
                os.rename(new, final)
            except OSError:  # another job made it first: used if it holds the same
                if not copy_holds(final, blobs):
                    raise
                remove_copy(new)
        except BaseException:
            with contextlib.suppress(OSError):
                remove_copy(new)
            raise
    with contextlib.suppress(OSError):  # used now: pruned as old only once unused for days
        os.utime(final)
    return final / GUARD_CODE[0], blobs


def copy_changed(commit, copy, blobs):
    """After a job, None when the clean copy of the guard it ran is still as
    it was made (clean_guard). One that changed is removed, so nothing runs
    it: a hook that names it then refuses every call. Returns the problem."""
    if copy_holds(copy, blobs):
        return None
    try:
        remove_copy(copy)
    except OSError as error:
        return (f'the clean copy of the guard from {commit[:12]} changed while the job ran, and '
                f'could not be removed ({error}); remove {home_path(copy)} by hand before the '
                'next job')
    return (f'the clean copy of the guard from {commit[:12]} changed while the job ran; the '
            'bridge removed it, so no session runs it, and the next job makes it again')


def outside_guard_record():
    """The file naming the commit of the clean copy that Codex sessions
    started outside every Brickson checkout run for each call whose
    folder, as Codex gives it, is one (the adapter's outside_copy). The
    bridge writes it each time it makes a clean copy of origin/main's
    guard, for a job or for `status`."""
    return guard_home() / 'outside'


def record_commit(entry, commit):
    """Write commit in entry, a file of the guard store that names the clean
    copy something runs, replacing the one it named, in one step."""
    entry.parent.mkdir(parents=True, exist_ok=True)
    handle, staged = tempfile.mkstemp(prefix='.new-', dir=entry.parent)
    try:
        with os.fdopen(handle, 'w') as file:
            file.write(commit + '\n')
        os.replace(staged, entry)
    except BaseException:
        with contextlib.suppress(OSError):
            os.unlink(staged)
        raise


def recorded_commit(entry):
    """The commit entry names (record_commit), or None."""
    data = read_regular(entry)
    return None if data is None else data.decode('ascii', 'replace').strip()


def record_outside_guard(commit):
    """Name commit's clean copy as the one for Codex sessions started
    outside every Brickson checkout."""
    record_commit(outside_guard_record(), commit)


def outside_commit():
    """The commit outside_guard_record names, or None."""
    return recorded_commit(outside_guard_record())


def agy_hook_record():
    """The file naming the commit of the clean copy agy's guard hook runs,
    so prune_guard_copies never removes it."""
    return guard_home() / 'agy' / 'commit'


def agy_hook_commit():
    """The commit agy_hook_record names, or None."""
    return recorded_commit(agy_hook_record())


def registered_commits():
    """The commits the registrations name now, whatever checkout each is for,
    the one kept for Codex sessions started outside every checkout, and the
    one agy's guard hook runs."""
    found = {outside_commit(), agy_hook_commit()} - {None}
    with contextlib.suppress(OSError):
        for entry in (guard_home() / 'checkouts').iterdir():
            data = read_regular(entry)
            if data is not None:
                found.add(data.decode('ascii', 'replace').strip())
    return found


def prune_guard_copies(days=7):
    """Remove the copies no registration names that have not been used for
    days (clean_guard makes a copy new again each time a job uses it), and
    folders an interrupted clean_guard left (.new-, .old-) older than a
    day. A copy still named, or just made or used, is never removed. What cannot
    be removed is left for the next job; it holds only the guard's code."""
    now, named = time.time(), registered_commits()
    with contextlib.suppress(OSError):
        for entry in (guard_home() / 'copies').iterdir():
            try:
                age = now - entry.lstat().st_mtime
                if entry.name.startswith('.'):
                    if age > 86400:
                        remove_copy(entry)
                elif entry.name not in named and age > days * 86400:
                    remove_copy(entry)
            except OSError:
                continue


def register_guard(checkout, commit):
    """Tell the guard's adapter to run commit's clean copy in checkout."""
    record_commit(guard_registration(checkout), commit)


def unregister_guard(checkout):
    """Take the registration away: the adapter runs the checkout's own
    guard there again."""
    with contextlib.suppress(FileNotFoundError):
        guard_registration(checkout).unlink()


def registered_commit(checkout):
    """The commit the registration for checkout names, or None."""
    return recorded_commit(guard_registration(checkout))


def sandbox_reaches_copies(policy, checkout, tmpdir):
    """Where Codex's record of a turn (its file_system_sandbox_policy) says
    commands could write that reaches the bridge's clean copies of the
    guard (guard_home()), as words; empty when none does. An entry that
    writes (access write, or a mode this bridge does not know; read and
    deny never) reaches them when its folder is theirs, above them or
    inside them (reaches). The root, Codex's minimal set, a special
    folder this bridge does not know, a $TMPDIR it was not told and an
    entry it cannot read all count as reaching them: unknown is never
    safe. Special folders as codex-rs's protocol names them
    (FileSystemSpecialPath: root, minimal, project_roots, tmpdir,
    slash_tmp, unknown)."""
    if not isinstance(policy, dict) or policy.get('kind') != 'restricted' or \
            not isinstance(policy.get('entries'), list):
        return [f'a sandbox that is not a restricted list ({str(policy)[:80]})']
    store = guard_home()
    found = []
    for entry in policy['entries']:
        if not isinstance(entry, dict) or not isinstance(entry.get('path'), dict):
            found.append(f'an entry the bridge cannot read ({str(entry)[:80]})')
            continue
        if entry.get('access') in ('read', 'deny', 'none'):
            continue
        place, where = entry['path'], None
        if place.get('type') == 'path' and isinstance(place.get('path'), str):
            where = place['path']
        elif place.get('type') == 'special' and isinstance(place.get('value'), dict):
            kind, subpath = place['value'].get('kind'), place['value'].get('subpath')
            if kind in ('project_roots', 'current_working_directory'):
                where = os.path.join(str(checkout), subpath) if isinstance(subpath, str) \
                    else str(checkout)
            elif kind == 'slash_tmp':
                where = '/tmp'
            elif kind == 'tmpdir':
                where = tmpdir
                if not where:
                    found.append(f'{entry.get("access")} access to $TMPDIR, which is not set')
                    continue
        if not where:
            found.append(f'{entry.get("access")} access to {str(place)[:80]}')
            continue
        if reaches(where, store):
            found.append(f'{entry.get("access")} access to {where}')
    return found


# The folders a write job's wall lets commands write (codex_job_wall), as
# codex-rs names them: the folder Codex runs in, /tmp and $TMPDIR.
WRITE_SANDBOX = {'kind': 'restricted', 'entries': [
    {'path': {'type': 'special', 'value': {'kind': kind}}, 'access': 'write'}
    for kind in ('project_roots', 'slash_tmp', 'tmpdir')]}


def write_sandbox_reaches_copies(checkout, tmpdir):
    """sandbox_reaches_copies for the folders a write job's sandbox will
    write before it starts (WRITE_SANDBOX), checkout being the folder
    Codex will run in and tmpdir the $TMPDIR it will be given: known
    before the job, so checked before anything is made, copied or
    registered for it (Codex, on this pull request before it opened). The
    record check after the job stays, for settings no one can know
    before it (codex_outcome)."""
    return sandbox_reaches_copies(WRITE_SANDBOX, checkout, tmpdir)


def file_identity(path):
    """What the file or folder at path is, (device, inode), whatever name
    reaches it; None where nothing is."""
    try:
        info = os.stat(path)
    except OSError:
        return None
    return info.st_dev, info.st_ino


def reaches(where, store, identity=file_identity):
    """Whether writing where reaches store: where is store, inside it or
    above it. By real path first; then by what each folder is, since on a
    volume that does not tell capitals apart, as macOS sets up APFS,
    another spelling names the same folder (Codex, on this pull request
    before it opened): where reaches store when where, or a folder it sits
    in, is store, or when where is a folder store sits in. A folder that
    is not there yet is judged by the folders above it that are."""
    real, store = os.path.realpath(where), os.path.realpath(store)
    if os.path.commonpath([real, store]) in (real, store):
        return True
    mine = identity(store)
    if mine is not None and any(identity(str(folder)) == mine
                                for folder in (Path(real), *Path(real).parents)):
        return True
    above = {identity(str(folder)) for folder in (Path(store), *Path(store).parents)}
    above.discard(None)
    return identity(real) in above


def keep_guard_code(checkout, agent='agy'):
    """The guard's own code in the job's checkout (GUARD_CODE), each as
    (bytes, mode), read without following a link, before an agy or Codex
    job."""
    kept = {name: read_plain(checkout, name) for name in GUARD_CODE}
    missing = [name for name, files in kept.items() if files is None]
    if missing:
        raise Stop(f'{", ".join(missing)} in {checkout} is not a plain file; the bridge keeps '
                   f'the guard\'s code before {"an" if agent == "agy" else "a"} {agent} job, to '
                   'put it back after')
    return kept


def restore_guard_code(checkout, saved, start, agent='agy', restore=True):
    """After an agy or Codex job, however it ended, put back any of the
    guard's own code the job changed in the working tree, without
    following a link, and say whether the job's commits (since start)
    change it. The commits stay for the thread to read; the folder then
    shows the earlier code as an uncommitted change, so the next job there
    is refused until a thread has dealt with them. Commits that change it
    on the way and end with the code the branch began with leave the
    folder clean, so they are named too. A job can leave git unable to
    read the checkout; the job then says its commits could not be
    checked, and still ends with done. Returns summary.json's guard_code,
    the job's status when the guard's code was changed or could not be
    checked, and how the code stands: 'as it was' (unchanged, or put
    back), 'not put back', or 'left'. Without restore (a Codex read job or
    review, whose sandbox does not write the checkout, a thread's own
    worktree), a change is reported and left as it is, since it may be
    the thread's own edit (Codex, on this pull request before it opened).
    (A Codex job cannot commit: its sandbox keeps git's folder read-only.)"""
    next_job = f'the next {agent} job there'
    notes, problems, standing = [], [], 'as it was'
    changed = [name for name in GUARD_CODE if read_plain(checkout, name) != saved[name]]
    if changed and not restore:
        standing = 'left'
        names = ', '.join(changed)
        notes.append(f'changed while the job ran ({names}); left as it is: the job was given '
                     'the checkout read-only, so the change may be a thread\'s own')
        problems.append(f'the guard\'s code changed while the job ran ({names}); left as it is, '
                        'since the job was given the checkout read-only and the change may be a '
                        'thread\'s own: read it before anything runs there')
    elif changed:
        names = ', '.join(changed)
        try:
            for name in changed:
                put_plain(checkout, name, *saved[name])
            if any(read_plain(checkout, name) != saved[name] for name in GUARD_CODE):
                raise OSError('it still differs after being written')
            notes.append(f'changed by the job ({names}) and put back')
            problems.append(f'changed the guard\'s code ({names}); the bridge put it back')
        except Exception as error:  # whatever stops it, the job still ends with done
            standing = 'not put back'
            notes.append(f'changed by the job ({names}); not put back: {error}')
            problems.append(f'changed the guard\'s code ({names}), and the bridge could not put '
                            f'it back ({error}): {checkout} holds a changed guard until it is '
                            'restored from origin/main')
    listed = touched = b''
    try:
        if start:
            head = git(checkout, 'rev-parse', '--verify', 'HEAD^{commit}')
            if head != start:
                listed = git(checkout, '--literal-pathspecs', 'diff', '--name-only', '-z', start,
                             head, '--', *GUARD_CODE, raw=True)
                # Every commit the job added, not only where they end: one
                # can change the guard's code and a later one put it back
                # (cubic, on #109). --full-history, so a side branch that a
                # merge took nothing from is still read; -m, so a merge is
                # compared with each of its parents.
                touched = git(checkout, '--literal-pathspecs', 'log', '--full-history', '-m',
                              '--name-only', '-z', '--format=', f'{start}..{head}', '--',
                              *GUARD_CODE, raw=True)
    except Stop as error:
        notes.append(f'what the job committed could not be read ({error})')
        problems.append('the bridge could not check whether the job\'s commits change the '
                        f'guard\'s code ({error}); read its commits before {next_job}')
    else:
        committed = sorted(os.fsdecode(name) for name in listed.split(b'\0') if name)
        if committed and standing == 'as it was':
            names = ', '.join(committed)
            notes.append(f'the job\'s commits change it ({names}); the working tree has the '
                         'earlier code')
            problems.append(f'its commits change the guard\'s code ({names}); the bridge put the '
                            f'earlier code back in the working tree, so {checkout} is not clean '
                            f'and {next_job} is refused until a thread has dealt with them')
        elif committed:  # never "put back" after a put-back that failed
            names = ', '.join(committed)
            notes.append(f'the job\'s commits change it ({names})')
            problems.append(f'its commits change the guard\'s code ({names}); read them before '
                            f'{next_job}')
        between = sorted({os.fsdecode(name.strip()) for name in touched.split(b'\0')}
                         .intersection(GUARD_CODE).difference(committed))
        if between:
            names = ', '.join(between)
            notes.append(f'commits the job added change it ({names}), and the branch ends '
                         'with the code it began with')
            problems.append(f'commits the job added change the guard\'s code ({names}), though '
                            'the branch ends with the code it began with; read them before '
                            'they are pushed')
    return '; '.join(notes) or 'unchanged', '; '.join(problems) or None, standing


def remove_entry(folder, name):
    """Remove name in the folder handle folder, and everything under it,
    without following a link: a link is removed, never followed. However
    deep it goes, one folder is open at a time, and the way back up is
    checked: a folder moved meanwhile must not have another emptied."""
    def place(handle):
        about = os.fstat(handle)
        return about.st_dev, about.st_ino
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    handle, above, names = os.dup(folder), [], [name]
    try:
        while names or above:
            if not names:
                back, names = above.pop()
                emptied, handle = handle, os.open('..', flags, dir_fd=handle)
                os.close(emptied)
                if place(handle) != back:
                    raise OSError(f'{names[-1][:80]} was moved while it was being removed')
                os.rmdir(names.pop(), dir_fd=handle)
            elif not stat.S_ISDIR(os.stat(names[-1], dir_fd=handle,
                                          follow_symlinks=False).st_mode):
                os.unlink(names.pop(), dir_fd=handle)
            else:
                with contextlib.suppress(OSError):  # an empty one need not be opened to go
                    os.rmdir(names[-1], dir_fd=handle)
                    names.pop()
                    continue
                above.append((place(handle), names))
                outer, handle = handle, os.open(names[-1], flags, dir_fd=handle)
                os.close(outer)
                names = os.listdir(handle)
    finally:
        os.close(handle)


def clear_guard_caches(checkout):
    """Remove the bytecode caches beside the guard's code (GUARD_CACHES)
    in agy's folder, before an agy job and after it, however it ended.
    Returns summary.json's guard_cache, and a problem when one could not be
    removed."""
    removed, problems = [], []
    for name in GUARD_CACHES:
        *parts, last = name.split('/')
        try:
            folder = open_folder(checkout, parts)
        except FileNotFoundError:
            continue
        except OSError as error:
            problems.append(f'{name}: {error}')
            continue
        try:
            os.stat(last, dir_fd=folder, follow_symlinks=False)
        except FileNotFoundError:
            os.close(folder)
            continue
        except OSError as error:
            os.close(folder)
            problems.append(f'{name}: {error}')
            continue
        try:
            remove_entry(folder, last)
            removed.append(name)
        except OSError as error:
            problems.append(f'{name}: {error}')
        finally:
            os.close(folder)
    note = f'removed {", ".join(removed)}' if removed else 'none'
    if problems:
        names = '; '.join(problems)
        return (f'{note}; not removed: {names}',
                f'the bridge could not remove the guard\'s bytecode cache ({names}): the guard in '
                f'{checkout} may run code the bridge did not put back until it is removed')
    return note, None


def project_folders(project):
    """The folders an agy project file names, resolved."""
    folders = []
    try:
        resources = project['projectResources']['resources']
    except (KeyError, TypeError):
        return folders
    for resource in resources if isinstance(resources, list) else []:
        if not isinstance(resource, dict):
            continue
        uri = (resource.get('gitFolder') or {}).get('folderUri') or resource.get('folderUri')
        if isinstance(uri, str) and uri.startswith('file://'):
            folders.append(str(Path(os.path.expanduser(uri[len('file://'):])).resolve()))
    return folders


def standing_grants(value):
    """Every `allow` rule anywhere in value (an agy project or settings
    file): a standing grant lets a command run, outside the sandbox,
    without asking."""
    found = []
    if isinstance(value, dict):
        for key, inner in value.items():
            if key == 'allow' and isinstance(inner, list):
                found += [str(rule) for rule in inner]
            else:
                found += standing_grants(inner)
    elif isinstance(value, list):
        for inner in value:
            found += standing_grants(inner)
    return found


def agy_project(checkout):
    """The id of agy's project for its folder, or None before the first
    job, which makes it (--new-project). agy runs a session's commands in
    its project's folders, so the project must hold that folder alone. It
    must grant nothing: the owner's default project allows pushes, merges
    and GitHub writes, and a granted command runs outside the sandbox
    (2026-12-07). Global grants would apply to it too."""
    base = Path(os.path.expanduser(AGY_PROJECTS))
    found = []
    for path in sorted(base.glob('*.json')) if base.is_dir() else []:
        try:
            project = json.loads(path.read_text())
        except (OSError, ValueError):
            continue
        folders = project_folders(project)
        if str(checkout) in folders:
            found.append((path, project, folders))
    try:
        config = json.loads(Path(os.path.expanduser(AGY_CONFIG)).read_text())
    except (OSError, ValueError):
        config = {}
    granted = standing_grants((config.get('userSettings') or {}).get('globalPermissionGrants')
                              if isinstance(config, dict) else None)
    if granted:
        raise Stop(f'agy has {len(granted)} global permission grants, which every bridge job '
                   'would get; remove them in agy\'s /permissions before handing it a job')
    if not found:
        return None
    if len(found) > 1:
        raise Stop(f'{len(found)} agy projects name {checkout} ('
                   + ', '.join(path.name for path, _project, _folders in found)
                   + '); a bridge job needs exactly one')
    path, project, folders = found[0]
    if folders != [str(checkout)]:
        raise Stop(f'agy\'s project for {checkout} ({path.name}) also names other folders, where '
                   'its commands could run')
    granted = standing_grants(project)
    if granted:
        raise Stop(f'agy\'s project for {checkout} ({path.name}) grants {len(granted)} standing '
                   'permissions, which would let a job\'s commands run outside the sandbox; '
                   'remove them in agy\'s /permissions')
    if not isinstance(project.get('id'), str) or not project['id']:
        raise Stop(f'agy\'s project for {checkout} ({path.name}) has no id')
    return project['id']


def refresh_agy_folder(checkout):
    """agy's folder detached at the latest origin/main before a job, so
    the guard the bridge asks, and the code it runs, are main's."""
    git(checkout, *FETCH_MAIN, stoppable=True)
    git(checkout, 'checkout', '-q', '--detach', 'origin/main')


def start_agy_branch(checkout, branch):
    """A write job's new branch in agy's folder, at origin/main. A branch
    that already exists is refused, never reused or reset."""
    refuse_taken_branch(checkout, branch)
    git(checkout, 'switch', '-q', '-c', branch, '--no-track', 'origin/main')


def start_branch(folder, branch):
    if git(folder, 'status', '--porcelain', '--untracked-files=no'):
        raise Stop(f'{folder} has uncommitted changes; the job needs a clean start')
    refuse_taken_branch(folder, branch)
    git(folder, *FETCH_MAIN, stoppable=True)
    git(folder, 'switch', '-q', '-c', branch, '--no-track', 'origin/main')


def hold_checkout(checkout, holders='another bridge job'):
    """An exclusive lock on the checkout for this job's whole run, so two
    jobs never share one (agy's folder is shared by every agy job). Kept
    until the process ends. holders names who can hold it, for the
    refusal while one does."""
    git_dir = Path(git(checkout, 'rev-parse', '--absolute-git-dir'))
    try:
        handle = open(git_dir / 'agent-bridge.lock', 'w')
    except OSError as error:
        raise Stop(f'could not take the lock on {checkout} ({error})') from error
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        handle.close()
        raise Busy(f'{holders} is using {checkout}; try again once it ends (a job ends with a '
                   '`done` file in its job folder)')
    HELD.append(handle)


def hold_agy_folder():
    """agy's own clone, held. Whether the folder is agy's clone is asked of
    git first (agy_clone_problem), so a folder that is not is never held,
    and its guard never run; the folder is held next, and only then is it
    checked as a Brickson checkout, since a running job's agent may change
    the files that check reads (review of #140 before its last push).
    Raises Busy while a job or another `status` holds it."""
    folder = Path(os.path.expanduser(AGY_FOLDER))
    if not folder.is_dir():
        raise Stop(f'agy\'s folder, {AGY_FOLDER}, is missing: set it up as docs/AGENT-BRIDGE.md, '
                   '"Setting up the agy folder", shows')
    top = Path(git(folder.resolve(), 'rev-parse', '--show-toplevel')).resolve()
    common = Path(git(top, 'rev-parse', '--path-format=absolute', '--git-common-dir')).resolve()
    problem = agy_clone_problem(top, common)
    if problem:
        raise Stop(f'agy works only in its own clone, {AGY_FOLDER}: {problem} '
                   '(docs/AGENT-BRIDGE.md, "Setting up the agy folder")')
    # `status` holds agy's folder for a moment too, and leaves no `done`;
    # it holds no other checkout (review of #140 before its last push).
    hold_checkout(top, holders='another agy job or `status`')
    return brickson_checkout(folder, agy=True)


def require_clean(checkout):
    if changed_files(checkout):
        raise Stop(f'{checkout} has uncommitted changes or new files outside build/; '
                   'an agent shares nobody\'s uncommitted work, so the job needs it clean')


def make_job_folder(checkout, agent, kind):
    """A new folder for the job under the checkout's build/, with a handle
    on it taken before the agent starts (see write_in). An agent can write
    under build/, so a link left there by an earlier job is refused rather
    than followed. The job is listed and its folder printed only once
    everything it needs before its agent starts is made (announce_job)."""
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    base = checkout / 'build' / 'agent-bridge'
    for part in (base.parent, base):
        if part.is_symlink():
            raise Stop(f'{part} is a link; a job folder is made only inside the checkout')
    base.mkdir(parents=True, exist_ok=True)
    for number in range(1, 100):
        folder = base / (f'{stamp}-{agent}-{kind}' + (f'-{number}' if number > 1 else ''))
        try:
            folder.mkdir()
        except FileExistsError:
            continue
        try:
            FOLDERS[folder] = os.open(str(folder), os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        except OSError:
            # Made just now and still empty (review of #140 before its last
            # push).
            try:
                folder.rmdir()
            except OSError as error:
                say(f'agent-bridge: could not take away the job folder {folder} ({error}); '
                    'remove it by hand', sys.stderr)
            raise
        return folder
    raise Stop(f'too many jobs started at once in {base}')


def announce_job(folder, agent, kind):
    """List the job, then print its folder: the last step of its set-up,
    so a job refused by a check or an earlier step is never listed or
    printed (CodeRabbit, on #140). One whose folder cannot be printed (its
    output closed) is listed already: it is taken back like any other, and
    `jobs` lists it as one whose folder is gone (review of #140 before its
    last push), unless the bridge was told to stop by then, as a hangup
    that closes the terminal tells it: then it ends `stopped` with `done`,
    as every job told to stop once listed does (Codex, on #142)."""
    # The last point a stop takes the job back: once the job is listed, it
    # ends with done whenever a stop comes (run()).
    stop_point()
    # Listed first, so `result` finds the process of a job whose folder a
    # thread has just been given (CodeRabbit, on #140).
    note_job(folder, agent, kind)
    try:
        # At once, so a thread waiting on a background job learns where it
        # is.
        write_line(f'Job folder: {folder}', sys.stdout)
    except (OSError, OutputStopped):
        # What the output still holds goes nowhere, or Python's own flush on
        # exit fails on it again and the bridge ends with exit 120 and
        # Python's error, not its own (Python's documentation, the signal
        # module's "Note on SIGPIPE"; review of #140 before its last push),
        # or, an output nobody reads, waits on it again.
        os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())
        if STOPS:  # past the cutoff: the stop, not the closed output, ends the job
            return
        raise


class OutputStopped(BaseException):
    """The bridge was told to stop while a line waited for room on its
    output (write_line). Like KeyboardInterrupt, not an Exception, so no
    handler takes it for a failed step."""


# The most characters write_line writes at once: at most 512 bytes in UTF-8,
# which a pipe or terminal that select() says has room takes without
# waiting (a pipe has room for PIPE_BUF bytes, 512 on macOS, once select
# says so).
WRITE_CHUNK = 128


def has_room(stream, seconds):
    """Whether stream has room for WRITE_CHUNK characters, waiting up to
    seconds for it. One that is not a file (a test's capture) always has."""
    try:
        number = stream.fileno()
    except (OSError, ValueError):
        return True
    return bool(select.select([], [number], [], seconds)[1])


def write_line(text, stream, end='\n'):
    """print(text, end=end, flush=True), but never waiting on an output once
    the bridge is told to stop. A stop is noted (note_stop), and Python
    retries a write a signal cuts short once the handler returns (PEP 475),
    so a stop that came while a line waited for room on an output whose
    reader holds it open and reads nothing (a pipe, or a terminal paused
    with Ctrl-S) waited with it, and the bridge kept what it held, agy's
    folder say, until someone read (CodeRabbit, on #142). The line is
    written WRITE_CHUNK characters at a time, each once select() says the
    output has room for it, waited for in slices of STOP_SLICE seconds:
    once a stop is noted, an output with no room ends the line with
    OutputStopped, and the caller makes that output go nowhere (say,
    announce_job), since what Python holds for it would wait again at exit.
    An output with room still takes the line, stop or not. An output whose
    reader is gone raises OSError, as print does."""
    line = text + end
    for start in range(0, len(line), WRITE_CHUNK):
        while not has_room(stream, STOP_SLICE):
            if STOPS:
                raise OutputStopped()
        print(line[start:start + WRITE_CHUNK], file=stream, end='', flush=True)


def say(text, stream=None, end='\n'):
    """Print text and say whether it was printed. An output nobody reads
    any more takes nothing from the bridge: what it holds goes nowhere, so
    Python's own flush on exit cannot fail on it again and end the bridge
    with exit 120 and Python's error, not its own (as announce_job; review
    of #140 before its last push); nor does one whose reader reads nothing
    keep a stopped bridge waiting (write_line)."""
    stream = stream or sys.stdout
    try:
        write_line(text, stream, end)
        return True
    except (OSError, OutputStopped):
        os.dup2(os.open(os.devnull, os.O_WRONLY), stream.fileno())
        return False


def drop_job_folder(folder):
    """Take away the folder of a job that never started: only the bridge
    has written in it, and nothing of it was listed or printed."""
    handle = FOLDERS.pop(folder, None)
    if handle is not None:
        os.close(handle)
    try:
        shutil.rmtree(folder)
    except OSError as error:
        say(f'agent-bridge: could not take away the job folder {folder} ({error}); remove it '
            'by hand', sys.stderr)


def start_output(out):
    """The agent's output files, made empty before it starts, and the
    folder that keeps gh signed out (job_environment), so that everything a
    job makes before its agent runs is made while what was made can still
    be taken back (SetUp; review of #140 before its last push)."""
    for name in ('output.txt', 'stderr.txt'):
        write_in(out, name, '')
    os.mkdir('gh-signed-out', 0o755, dir_fd=FOLDERS[out])


class SetUp:
    """Everything a job makes before its agent starts: its worktree or
    branch, job folder, brief.md, Codex's answer folder, command.json, the
    agent's output files and the folder that keeps gh signed out; the job
    is listed and its folder printed last. Each step that makes something
    adds how to take it back, and if a later step raises, what was made is
    taken back in reverse; one that fails is named and the rest still run.
    A check's refusal, or a file that cannot be made (OSError), then ends
    the job plainly (Stop, exit 2), never in a Python error that leaves the
    branch behind, so the same topic can be handed off again (CodeRabbit,
    on #140). Busy takes nothing back: another job holds what was made, and
    taking it back would remove that job's checkout under it (CodeRabbit,
    on #140). A stop (TERM, HUP or Ctrl-C) is noted, never raised where it
    lands (main()), and ends the job at the next step: on entry, after each
    step that makes something, and before the job is announced
    (stop_point), so what was made is taken back like any other refusal and
    no step, git's least of all, is cut off half way."""

    def __init__(self):
        self.undo = []

    def made(self, take_back):
        self.undo.append(take_back)  # first, so a stop takes back this step too
        stop_point()

    def __enter__(self):
        stop_point()
        return self

    def __exit__(self, kind, error, _trace):
        if error is None or isinstance(error, Busy):
            return False
        for take_back in reversed(self.undo):
            try:  # each runs, whatever an earlier one met
                take_back()
            except Exception as failure:  # named below, never silent
                # Through say(): a message nobody reads (a closed pipe) never
                # stops the take-backs left (CodeRabbit, on #140's last push).
                say(f'agent-bridge: could not take back part of what was made for the job '
                    f'({failure}); see what is left with `git worktree list` and `git branch`, '
                    'and remove it by hand', sys.stderr)
        if isinstance(error, OSError):
            raise Stop(f'the job could not be set up: {error}') from error
        return False


def note_job(folder, agent, kind):
    """Add the job to the list `jobs` reads (CACHE/jobs.jsonl). A list
    that cannot be written loses only that view of the job."""
    try:
        cache = Path(os.path.expanduser(CACHE))
        cache.mkdir(parents=True, exist_ok=True)
        with open(cache / 'jobs.jsonl', 'a') as jobs:
            jobs.write(json.dumps({'folder': str(folder), 'agent': agent, 'kind': kind,
                                   'pid': os.getpid(), 'started': folder.name[:16]}) + '\n')
    except OSError as error:
        say(f'agent-bridge: the list of jobs could not be written ({error})', sys.stderr)


# The hash of each file the bridge wrote in a job folder, by (folder, name),
# for the record of the job's end (note_end).
WRITTEN = {}


def write_in(out, name, text):
    """Write a whole file (text, or a picture's bytes) into a job folder without following a link the
    agent may have left in its place: the text goes into a new file with a
    fresh name, made through the folder's handle, which is then renamed
    over the old entry. A rename replaces a link; it never follows one. A
    folder in its place, which a rename cannot replace, is moved aside
    first, under a name that says the job left it, never written into or
    removed: a write job's agent can write in its job folder, and the
    bridge would otherwise end with a Python error and no done (CodeRabbit,
    on #140's last push)."""
    folder = FOLDERS[out]
    temp = f'.{name}.{secrets.token_hex(8)}'
    handle = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o644,
                     dir_fd=folder)
    data = text if isinstance(text, bytes) else text.encode('utf-8')
    try:
        with os.fdopen(handle, 'wb') as file:
            file.write(data)
        try:
            os.replace(temp, name, src_dir_fd=folder, dst_dir_fd=folder)
        except IsADirectoryError:
            os.rename(name, f'{name}.left-by-the-job-{secrets.token_hex(4)}', src_dir_fd=folder,
                      dst_dir_fd=folder)
            os.replace(temp, name, src_dir_fd=folder, dst_dir_fd=folder)
    except BaseException:
        try:
            os.unlink(temp, dir_fd=folder)
        except OSError:
            pass
        raise
    WRITTEN[str(out), name] = digest(data)


def read_answer(path):
    """The text of an agent's answer file, never read through a link or
    from anything but a plain file (read_regular)."""
    data = read_regular(path)
    return '' if data is None else data.decode('utf-8', errors='replace')


def changed_files(checkout):
    """Every changed or new file outside build/, as (status line, path,
    the path a rename or copy came from or None),
    from git's porcelain status with -z. Without -z, git quotes a name with
    letters outside ASCII, quotes, backslashes or control characters, and
    escapes them ("r\\303\\251sum\\303\\251.md"), so the file could not be
    found to compare (Codex, on #91). With it, each entry is the two
    status letters, a space and the path as it is on disk, ended by a NUL,
    and a rename or copy is followed by the path it came from. A line's
    first letter can be a space (" M a"), so nothing is stripped. A status
    git cannot give stops the caller: a failed `git status` prints nothing,
    which would read as a folder with nothing changed (CodeRabbit, on
    #108)."""
    fields = iter(git(checkout, 'status', '--porcelain', '-z', '--untracked-files=all',
                      raw=True).split(b'\0'))
    files = []
    for field in fields:
        if len(field) < 4:
            continue
        code, path = field[:2].decode('ascii', 'replace'), os.fsdecode(field[3:])
        source = os.fsdecode(next(fields, b'')) if 'R' in code or 'C' in code else None
        if path.startswith('build/') and (source is None or source.startswith('build/')):
            continue
        files.append((f'{code} {source} -> {path}' if source is not None else f'{code} {path}',
                      path, source))
    return sorted(files)


def git_state(checkout):
    """Branch, commit, and every changed or new file with a hash of its
    contents, so a file rewritten in place shows too."""
    changed = changed_files(checkout)
    contents = {}
    for _line, name, _source in changed:
        path = checkout / name
        if path.is_file():
            contents[name] = hashlib.sha256(path.read_bytes()).hexdigest()
    return {'branch': git(checkout, 'branch', '--show-current', check=False),
            'head': git(checkout, 'rev-parse', 'HEAD', check=False),
            'changed': [line for line, _name, _source in changed], 'contents': contents}


def stop_group(process):
    """Stop the agent's process group. A command the agent ran in a
    session or group of its own is outside it: AgentProcesses stops
    those."""
    for sig, grace in ((signal.SIGTERM, 5), (signal.SIGKILL, 5)):
        try:
            os.killpg(process.pid, sig)
        except (ProcessLookupError, PermissionError):
            break
        try:
            process.wait(timeout=grace)
        except subprocess.TimeoutExpired:
            continue
        deadline = time.time() + grace
        while time.time() < deadline:
            try:
                os.killpg(process.pid, 0)
            except (ProcessLookupError, PermissionError):
                return
            time.sleep(0.1)


# How a Mac says what runs: this program, run as a child so that a stop or
# a time limit can end a question macOS is slow to answer. ps asks macOS
# for every process at once, and while a simulator starts that answer
# stands still, for up to 18 seconds on the owner's Mac, so a good job
# lost its commit. Asked for each process by itself, macOS had the whole
# list ready within 0.16 seconds all the while
# (docs/log/2027-01-02-codex-builds-the-app.md).
# scripts/simulator-load.py reads the list this way too. The sizes, and what
# stands where, are from xnu's bsd/sys/proc_info.h; an answer that does not
# fit, or that is wrong about this program itself, is no list.
MAC_PROCESSES = '''
import ctypes, errno, json, os, struct, sys

system = ctypes.CDLL("/usr/lib/libSystem.B.dylib", use_errno=True)
system.proc_listallpids.argtypes = [ctypes.c_void_p, ctypes.c_int]
system.proc_pidinfo.argtypes = [ctypes.c_int, ctypes.c_int, ctypes.c_uint64,
                                ctypes.c_void_p, ctypes.c_int]


def ask(pid, kind, layout):
    answer = ctypes.create_string_buffer(struct.calcsize(layout))
    ctypes.set_errno(0)
    # The 1 asks for a process that has ended and is not yet reaped too.
    size = system.proc_pidinfo(pid, kind, 1, answer, len(answer))
    if size == len(answer):
        return struct.unpack(layout, answer.raw)
    if size <= 0 and ctypes.get_errno() == errno.ESRCH:  # it has ended since
        return None
    raise OSError(ctypes.get_errno(), f"macOS answered {size} bytes for kind {kind}")


room = count = system.proc_listallpids(None, 0)
while count >= room:  # the first time, and when there are more than fitted
    room = count + 256
    pids = (ctypes.c_int * room)()
    count = system.proc_listallpids(pids, ctypes.sizeof(pids))
table = {}
for pid in pids[:count]:
    if pid > 0:
        numbers = ask(pid, 17, "=16xQQ24x")  # PROC_PIDUNIQIDENTIFIERINFO
        short = numbers and ask(pid, 13, "=IIII16s32x")  # PROC_PIDT_SHORTBSDINFO
        again = short and ask(pid, 17, "=16xQQ24x")
        # Another number: this one ended, and its pid went to one that
        # started after the list was asked for.
        if again and again[0] == numbers[0]:
            _, parent, group, state, name = short
            table[pid] = (parent, group, "Z" if state == 5 else "R", numbers[0],  # 5: SZOMB
                          name.split(b"\\0")[0].decode(errors="replace"), numbers[1])
me, parent = table.get(os.getpid()), table.get(os.getppid())
if not (me and parent and me[:2] == (os.getppid(), os.getpgrp()) and me[5] == parent[3]):
    sys.exit("macOS answers in a way this program does not know")
print(json.dumps(table))
'''


def macos_table(said):
    """What MAC_PROCESSES printed, as process_table gives it, a name's
    control characters shown as escapes, as ps shows them."""
    try:
        return {int(pid): (*entry[:4], literal(entry[4]), *entry[5:])
                for pid, entry in json.loads(said).items()}
    except (ValueError, AttributeError):
        return {}


def ps_table(said):
    """What ps printed, as process_table gives it."""
    table = {}
    for line in said.splitlines():
        parts = line.split(None, 9)  # the start time is five words: Mon Dec  7 05:57:38 2026
        if len(parts) >= 9 and all(part.isdigit() for part in parts[:3]):
            table[int(parts[0])] = (int(parts[1]), int(parts[2]), parts[3], ' '.join(parts[4:9]),
                                    os.path.basename(parts[9].strip()) if len(parts) > 9 else '')
    return table


# The command that lists the processes, and what reads its answer.
BY_PS = (['ps', '-A', '-o', 'pid=,ppid=,pgid=,stat=,lstart=,comm='], ps_table)
BY_MACOS = ([sys.executable, '-I', '-S', '-c', MAC_PROCESSES], macos_table)
LISTED_BY = BY_MACOS if sys.platform == 'darwin' else BY_PS
GAVE_WAY = 'gave way'  # process_table's answer when it gave way to a stop or a time limit


def process_table(give_way=False, within=10):
    """Every process that runs, or has ended and is not yet reaped, {pid:
    (parent, group, state, started, name)}, started being the number macOS
    gives each process once, or the start time ps shows, so a pid the
    system has since given to another process is never taken for the one
    seen. On a Mac a sixth is the number of the process that started it,
    which macOS keeps once that one has ended. None when the list cannot
    be read in 10 seconds. What reads it runs in a session of its own, so a
    terminal's Ctrl-C never cuts a reading short. With give_way, a stop
    the bridge is given before or during the reading ends it at once
    (child_run) and GAVE_WAY is returned: a look while the agent runs
    never holds up the stop that ends it (Codex, on #142).
    within, when less than 10, is the time left before the job's time
    limit: a reading still going then gives way too, and never holds up
    the time-out (CodeRabbit, on #142)."""
    command, read = LISTED_BY
    environment = {**plain_environment(), 'LC_ALL': 'C'}
    limit = min(10, within)
    try:
        if give_way:
            said = child_run(command, timeout=limit, env=environment)
        else:
            said = subprocess.run(command, capture_output=True, text=True, timeout=limit,
                                  stdin=subprocess.DEVNULL, env=environment,
                                  start_new_session=True)
    except Stopped:
        return GAVE_WAY
    except subprocess.TimeoutExpired:
        return GAVE_WAY if limit < 10 else None
    except (OSError, subprocess.SubprocessError):
        return None
    return read(said.stdout) or None if said.returncode == 0 else None


class AgentProcesses:
    """What an agent started, found by looking while it runs: every
    process below it, by parent, every process in a group with one of
    them, and on a Mac every process one of them started, each kept with
    what tells it from a later one of the same pid (process_table's
    started). Codex runs each command in a
    session of its own, which stopping the agent's group never reaches, and
    once the agent ends such a command belongs to launchd (2026-12-07): it
    is found only by having been seen. A group is followed from every
    process seen in it that is still listed, including one that has ended
    and is not yet reaped, which still holds the group's number (Codex, on
    #142), and for one reading after the last of them is gone, so a helper
    a command starts as it ends (in a TERM trap, say) is found there; never
    longer, since by then the group's number can belong to someone else's
    new group. A command that moved to a group of its own between two looks
    and whose parent has ended is found on a Mac by who started it, and is
    missed only when no look saw that one run either."""

    def __init__(self, root):
        self.root = root
        self.seen = {}  # pid: started, as process_table gives it
        self.unread = False  # whether the list could not be read at some look
        self.last = None  # the latest list read (from stop()'s own looks, once it starts)
        self.own_groups = {os.getpgrp()}
        self.readings = 0  # the lists read
        # Each group a process seen ran in: what its leader started as (None
        # when the leader had already ended), and the last reading that
        # saw a process seen in it (running, or ended and not yet reaped).
        self.groups = {}
        # Whether something the agent started may still run after stop():
        # a process named as still running, or a list that could not be read.
        self.may_still_run = False

    def present(self, table):
        """The processes seen that are still listed: same pid and same
        start, running or ended and not yet reaped (a zombie). A zombie
        still holds its group's number, so its group is followed from it;
        only live() ones are ever signalled."""
        return {pid for pid, started in self.seen.items() if pid in table
                and table[pid][3] == started}

    def live(self, table):
        """The processes seen that still run: present, and not ended (a
        zombie)."""
        return {pid for pid in self.present(table) if not table[pid][2].startswith('Z')}

    def look(self, give_way=False, within=10):
        """Add what runs below the agent now. Returns the list, or None.
        With give_way, a stop ends the look (process_table), which then
        counts as never taken: the look the stop takes next, before
        anything is stopped, takes its place. So does a look still going
        within seconds from now, when the job's time limit comes."""
        table = process_table(give_way, within)
        if table == GAVE_WAY:
            return None
        if table is None:
            self.unread = True
            return None
        self.readings += 1
        self.last = table
        if not self.seen and self.root in table:  # the agent itself, the first time
            self.seen[self.root] = table[self.root][3]
        children = {}
        for pid, entry in table.items():
            children.setdefault(entry[0], []).append(pid)
        # Again until a pass finds nothing new, so the group of a process
        # first seen at this reading is followed from this reading on: a
        # command seen once that ends before the next reading, leaving a
        # helper in its group, still leads to the helper (Codex, on #142).
        while True:
            live = self.live(table)
            # A command that ended before any reading saw it running still
            # leads to its group, and so to a helper it left there (Codex,
            # on #142).
            for pid in self.present(table):
                group = table[pid][1]
                if group not in self.own_groups and group not in (0, 1):
                    leader = self.groups.get(group,
                                             (table[group][3] if group in table else None,))[0]
                    self.groups[group] = (leader, self.readings)
            # A group whose leader is gone, or still the one seen, and whose
            # processes were seen at this reading or the one before.
            groups = {group for group, (leader, last) in self.groups.items()
                      if last >= self.readings - 1
                      and (group not in table if leader is None
                           else group not in table or table[group][3] == leader)}
            starters = set(self.seen.values())
            found = {pid for pid, entry in table.items()
                     if entry[1] in groups or starters.intersection(entry[5:])}
            todo = list(live | found)
            while todo:
                for child in children.get(todo.pop(), ()):
                    if child not in found:
                        found.add(child)
                        todo.append(child)
            new = {pid for pid in found - live
                   if pid > 1 and pid != os.getpid() and table[pid][1] not in self.own_groups
                   and self.seen.get(pid) != table[pid][3]}
            if not new:
                return table
            for pid in new:
                self.seen[pid] = table[pid][3]

    def look_again(self, tries=3):
        """look(), tried again when the list cannot be read: a reading that fails
        once must not leave a command running unstopped (CodeRabbit, on
        #140)."""
        for left in range(tries - 1, -1, -1):
            table = self.look()
            if table is not None or not left:
                return table
            time.sleep(0.2)

    def stop(self, grace=5):
        """Stop every process seen that still runs, and anything now below
        it, TERM then KILL, then KILL again to whatever has been seen
        running that no signal has reached: a helper a command starts in
        the moment KILL is sent, seen by a look while KILL works (CodeRabbit,
        on #140). Returns summary.json's left_running. A process counts as
        stopped only once a signal has reached it and a later reading
        shows it gone; one that ended before its signal was sent, one no
        signal could be sent to (another user's, say) and one never sent a
        signal are each named apart, by pid and start time, so a pid given
        to another process is never taken for one seen (CodeRabbit, on
        #140's last push). Sets may_still_run when a process is named as
        still running or the list could not be read at some look."""
        sent, refused, ended = {}, {}, {}  # (pid, start time): name
        table = None
        failed = False  # whether the list could not be read even when tried again
        # Only readings the stop takes say what ran when the agent ended
        # (review of #140 before its last push).
        self.last = None
        for number, sig in enumerate((signal.SIGTERM, signal.SIGKILL)
                                     + (signal.SIGKILL,) * LATE_KILLS):
            table = self.look_again()
            if table is None:
                failed = True
                break
            live = self.live(table) - {self.root}  # the agent's group is stop_group's
            # After TERM and KILL, only what no signal has reached or could
            # reach yet.
            targets = live if number < 2 else {
                pid for pid in live if (pid, table[pid][3]) not in sent.keys() | refused.keys()}
            if not targets:
                break
            reached = set()
            for pid in sorted(targets):
                key, name = (pid, table[pid][3]), table[pid][4] or '?'
                try:
                    os.kill(pid, sig)
                except ProcessLookupError:  # it ended after the reading
                    if key not in sent:
                        ended[key] = name
                    continue
                except OSError:
                    if key not in sent:
                        refused[key] = name
                    continue
                sent[key] = name
                refused.pop(key, None)
                reached.add(pid)
            deadline = time.monotonic() + grace
            while reached and time.monotonic() < deadline:
                # look(), so a helper a command starts as it stops is kept,
                # and stopped by the next pass even once its parent has
                # ended (CodeRabbit, on #140).
                reading = self.look()
                if reading is not None and not self.live(reading) & reached:
                    break
                time.sleep(0.2)
            table = None  # read before this signal: not a reading after it
        # A pass that finds nothing left to signal read the list after the last
        # signal and its grace, so that reading is the one that decides.
        if table is None and (sent or refused or ended) and not failed:
            table = self.look_again()
        # When the list cannot be read, the latest reading the stop took decides: what it
        # saw end was stopped, and what it saw running is named (review of
        # #140 before its last push).
        if table is None:
            table = self.last
        if table is None:
            still = {}
            unseen = set(sent)
        else:
            still = {(pid, table[pid][3]): table[pid][4] or '?'
                     for pid in self.live(table) - {self.root}}
            unseen = set(sent) & still.keys()
        blocked = {key: name for key, name in refused.items() if key in still}
        ended.update({key: name for key, name in refused.items() if key not in still})
        unsent = {key: name for key, name in still.items() if key not in sent and key not in refused}
        stopped = {key: name for key, name in sent.items() if key not in unseen}
        notes = []
        for group, words in ((stopped, ', and were stopped'),
                             (ended, ', and ended before a stop reached them'),
                             ({key: sent[key] for key in unseen},
                              ' and were sent a stop, but were not seen to end'),
                             (blocked, ' and could not be sent a stop'),
                             (unsent, ' and were not stopped')):
            if group:
                notes.append(f'{len(group)} process{"es" if len(group) > 1 else ""} it started '
                             f'still ran when it ended{words}: '
                             f'{", ".join(sorted(set(group.values())))}')
        note = '; '.join(notes) or 'none'
        if self.unread:
            note += ('; the bridge could not read the process list at some point, '
                     'so a command the agent started may still run')
        self.may_still_run = bool(unseen or blocked or unsent or self.unread or failed)
        return note


# What the agent left running, by job folder, for finish() to report, and
# the job folders whose stop may have left something running
# (AgentProcesses.may_still_run, left_running()).
LEFT_RUNNING = {}
MAY_STILL_RUN = set()
# Seconds to the first look at what the agent runs, then between looks.
LOOKS = (0.5, 1.5)
# KILL passes after TERM and KILL, each for what has been seen running that
# no signal has reached yet; a pass that finds none ends the stop.
LATE_KILLS = 3
# The longest the bridge waits on its agent, or on a child of its checks or
# set-up (child_run), before it looks again at whether it was told to stop.
STOP_SLICE = 0.2


SIGNALS = (signal.SIGINT, signal.SIGTERM, signal.SIGHUP)
STOPS = []  # the stops the bridge was given during the job


def note_stop(signum, _frame):
    """A stop (Ctrl-C, TERM, HUP) during a job is noted, never raised where
    it lands (main() installs this for the whole job): an exception there
    could cut git off half way (a lock left behind), skip the take-back of
    what was made, or leave the agent running with no done. Each step reads
    the note: before the agent starts the job is taken back (stop_point);
    while it runs, run() stops it at once; after it ends, nothing is
    committed (commit_work) and the job ends stopped, with done (finish())."""
    STOPS.append(signum)


class StatusStopped(BaseException):
    """`status` was told to stop: raised by status itself between its
    lines, once a stop is noted (note_stop). Like KeyboardInterrupt, not
    an Exception, so no check's handler takes it for a failed line."""


def stop_point(message='the bridge was told to stop before the job started'):
    """End the job here if the bridge has been told to stop: called
    between the steps of a job's checks and set-up, and never once the job
    is announced, since from then on it ends with done whenever a stop
    comes. Never inside git, a take-back or anything after the agent."""
    if STOPS:
        raise Stopped(message)


def group_left(group):
    """Whether anything of a process group is left. Sending it signal 0
    asks the system and sends nothing; a group the bridge may not signal
    is left too."""
    try:
        os.killpg(group, 0)
    except ProcessLookupError:
        return False
    except OSError:
        return True
    return True


def end_group(child, grace=0):
    """End child_run's child and everything in its process group (its
    own): TERM, then KILL once grace seconds pass (KILL alone with no
    grace), then reap the child. It never waits on the child's output,
    which a helper the child started can hold open (git's https remote,
    say): waiting on it waited for the helper (review of 8048d42). The
    group is signalled even after the child has ended, for a helper that
    outlived it: while any of the group runs, its number stays the group's
    own. Once the child is reaped and nothing of the group is left, the
    number may be given to another group, so once it is seen gone it is
    never asked about or sent anything again (Codex, on #142). A helper still cleaning up after TERM when the child
    has ended gets the rest of the grace too, never KILL the moment the
    child is reaped (CodeRabbit, on #142). It returns only once the group
    is seen gone, with no time limit: its caller then takes back what the
    check was given (a new worktree, say), which a member KILL has not
    ended yet (one held inside the system) could otherwise still be using
    (CodeRabbit, on #142). A group whose members have all ended but are not
    yet reaped still answers as left, for as long as a parent that never
    reaps them runs (on macOS too, measured), and holds nothing but its
    number: once the list shows nothing of it still running (group_ended), it
    counts as gone (CodeRabbit, on #146)."""
    gone = False  # once seen gone, never asked about or signalled again

    def seen_gone():
        nonlocal gone
        gone = gone or (child.returncode is not None and not group_left(child.pid))
        return gone

    def send(sig):
        nonlocal gone
        if seen_gone():
            return  # reaped, and its group gone: the number is no longer its own
        try:
            os.killpg(child.pid, sig)
        except ProcessLookupError:  # the whole group has ended: seen gone too
            gone = True
        except OSError:  # a group the bridge may not signal
            pass

    if grace:
        deadline = time.monotonic() + grace
        send(signal.SIGTERM)
        try:
            child.wait(timeout=grace)
        except subprocess.TimeoutExpired:
            pass
        while (child.returncode is not None and not seen_gone()
               and time.monotonic() < deadline):
            time.sleep(min(STOP_SLICE / 4, max(0, deadline - time.monotonic())))
    send(signal.SIGKILL)
    child.wait()
    # KILL again each time the group is seen left, which reaches a member the
    # first KILL missed and does nothing more to one it reached. On macOS a
    # group whose members have all ended answers as left (EPERM) until
    # launchd has reaped them, a few milliseconds (measured on the Mac).
    looked = time.monotonic()
    while not seen_gone():
        time.sleep(STOP_SLICE / 4)
        send(signal.SIGKILL)
        if not gone and time.monotonic() - looked >= 1:
            gone = group_ended(child.pid)
            looked = time.monotonic()


def group_ended(group):
    """Whether the list shows that nothing of a process group still runs: each
    process it lists in the group has ended (a zombie, state Z, which holds
    the group's number and nothing else until its parent reaps it), or it
    lists none. A list that cannot be read, or a member in any other state,
    is not: only what the list shows counts (CodeRabbit, on #146)."""
    table = process_table()
    return table is not None and all(
        entry[2].startswith('Z') for entry in table.values() if entry[1] == group)


def child_run(command, timeout=None, text=True, env=None, cwd=None, input=None, stoppable=True):
    """subprocess.run with the output kept and stdin closed (or given
    input), for a step that can wait (on the network, on an agent's own
    command, on the guard, or on the process list while the agent runs) and must give
    way to a stop: a job's checks and set-up, `status`'s questions, and a
    look at what the agent runs (process_table). The child runs
    in a session of its own, so a terminal's Ctrl-C or hangup reaches the
    bridge alone, which notes it (note_stop) and ends the child itself,
    and says it was told to stop (review of 8048d42). The child is waited
    on in slices of STOP_SLICE seconds: a stop noted meanwhile ends it and
    its group (end_group: TERM, then KILL after 5 seconds) and the job
    (Stopped) at once, even when the child ended in the same slice, when
    what it left in its group is ended all the same, with the same TERM
    and grace (Codex, on #142). Past timeout the group is
    killed and
    subprocess.TimeoutExpired raised, as subprocess.run does. With
    stoppable false, for a step no stop cuts short (the test of git,
    lazy_fetch_problem), the child runs to its end or its timeout whatever
    stops come, and the next look reads them."""
    if stoppable:
        stop_point()
    deadline = None if timeout is None else time.monotonic() + timeout
    stdin = subprocess.DEVNULL if input is None else subprocess.PIPE
    with subprocess.Popen(command, stdin=stdin, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, text=text, env=env, cwd=cwd,
                          start_new_session=True) as child:
        try:
            pending = input
            while True:
                left = STOP_SLICE if deadline is None else deadline - time.monotonic()
                try:
                    out, err = child.communicate(pending,
                                                 timeout=max(0.0, min(STOP_SLICE, left)))
                    if stoppable and STOPS:  # noted as it ended: what it left ends too
                        end_group(child, grace=5)
                        stop_point()
                    return subprocess.CompletedProcess(command, child.returncode, out, err)
                except subprocess.TimeoutExpired:
                    pending = None  # sent once; communicate keeps sending it
                if stoppable and STOPS:
                    end_group(child, grace=5)
                    stop_point()
                if deadline is not None and time.monotonic() >= deadline:
                    end_group(child)
                    raise subprocess.TimeoutExpired(command, timeout)
        except BaseException:
            if child.returncode is None:  # never left running, whatever ended the wait
                end_group(child)
            raise


def due(stopped, now, look_at, deadline):
    """What run()'s wait for the agent does next, once a wait on it ends
    with the agent still running: a stop first, then the time limit, and a
    look at what the agent runs only while there is time left before the
    limit, never once it has passed (CodeRabbit, on #142)."""
    if stopped:
        return 'stop'
    if now >= deadline:
        return 'time-out'
    if now >= look_at:
        return 'look'
    return 'wait'


def run(command, cwd, out, timeout_minutes, meanwhile=None, untold=()):
    """Run command with stdin closed, in a process group of its own,
    writing stdout and stderr to files. A stop the bridge was given before
    the agent starts, up to the moment it is started, means it never
    starts; one given while it runs is
    read within STOP_SLICE seconds, and the agent's group is stopped first,
    so the checkout's lock is never released while the agent still runs.
    Returns the exit code (None if it timed out, was stopped or never
    started), the seconds taken and whether the bridge was told to stop:
    'not-started' when that was before the agent started. meanwhile, when
    given, is called at each look at the agent's processes, with the
    seconds it has before the time limit, and once more when the agent has
    ended; it must not raise, and gives way to a stop and to that limit,
    as the look does. untold: the variables the agent is not told of."""
    started = time.time()
    if STOPS:
        LEFT_RUNNING[str(out)] = 'none'
        return None, 0.0, 'not-started'
    interrupted = False
    with open(out / 'output.txt', 'w') as stdout, open(out / 'stderr.txt', 'w') as stderr:
        try:
            environment = job_environment(out, untold)
            if STOPS:  # noted while the environment was made (Codex, on #142)
                LEFT_RUNNING[str(out)] = 'none'
                return None, 0.0, 'not-started'
            process = subprocess.Popen(command, cwd=str(cwd), stdin=subprocess.DEVNULL,
                                       stdout=stdout, stderr=stderr, start_new_session=True,
                                       env=environment)
        except OSError as error:  # not installed, or not runnable
            stderr.write(f'could not start {command[0]}: {error}\n')
            return 127, round(time.time() - started, 1), False
        processes = AgentProcesses(process.pid)
        deadline = time.monotonic() + timeout_minutes * 60
        look_at = time.monotonic() + LOOKS[0]
        try:
            while True:
                now = time.monotonic()
                try:
                    code = process.wait(timeout=max(0.0, min(STOP_SLICE, look_at - now,
                                                             deadline - now)))
                    break
                except subprocess.TimeoutExpired:
                    pass
                # A stop that came as the agent was started is read here too.
                step = due(bool(STOPS), time.monotonic(), look_at, deadline)
                if step == 'look':
                    # A stop noted meanwhile ends it at once, and so does the
                    # time limit; either is read right after it.
                    processes.look(give_way=True, within=deadline - time.monotonic())
                    if meanwhile:
                        meanwhile(deadline - time.monotonic())
                    look_at = time.monotonic() + LOOKS[1]
                    code = process.poll()  # ended during the look: it ended, never timed out
                    if code is not None:
                        break
                    step = due(bool(STOPS), time.monotonic(), look_at, deadline)
                if step == 'stop':
                    code, interrupted = None, True
                    break
                if step == 'time-out':
                    code = None
                    break
        finally:
            # A stop that comes during the clean-up is noted like any other
            # (note_stop): nothing cuts it short.
            processes.look()  # the last look, before anything is stopped
            stop_group(process)
            note = processes.stop()
            if process.poll() is None:  # the agent itself outlived stop_group
                note = ('' if note == 'none' else f'{note}; ') + ('the agent itself was sent a '
                                                                  'stop, but was not seen to end')
            LEFT_RUNNING[str(out)] = note
            if processes.may_still_run or process.poll() is None:
                MAY_STILL_RUN.add(str(out))
    if meanwhile:
        meanwhile()
    return code, round(time.time() - started, 1), interrupted


def left_running(out):
    """('left-running', words) when the stop at the end of the job may have
    left something the agent started running, or None. Its work is never
    committed: what still runs could go on changing it (CodeRabbit, on
    #140's last push)."""
    if str(out) in MAY_STILL_RUN:
        return ('left-running', 'something the agent started may still be running (left_running '
                                'says what)')
    return None


# How a job can end, most serious first. summary.json's `outcome` is the
# first of these that applies, and its `ok` is true only for `finished`:
# a job with any other outcome needs the thread to read why.
OUTCOMES = ('stopped', 'guard-changed', 'wrong-folder', 'changed-read-only', 'privacy-check',
            'unsafe-settings', 'left-running', 'not-signed-in', 'quota-exhausted', 'timed-out', 'failed',
            'unreadable', 'connectors-on', 'other-website', 'ended-by-permission', 'plugin-missing',
            'server-missing', 'tool-refused', 'picture-missing', 'not-committed', 'empty-answer',
            'model-not-confirmed', 'no-thinking', 'not-done', 'refused', 'finished')


def finish(out, checkout, before, run_result, extra, problems=()):
    """Write summary.json, then `done` last, with the final verdict, so a
    reader that waits for `done` never sees a verdict that later changes.
    problems are (outcome, words) pairs, outcome one of OUTCOMES. A job can
    leave git unable to read the checkout (an agent can break the settings
    every worktree shares). The job still ends with both files: the status
    says what could not be read, and the branch, commits and changed files
    are null (CodeRabbit, on #108). A job that did not finish says so
    first, then what else went wrong. What the agent of a write job says it
    left undone is repeated only where the work was committed, so where the
    privacy check passed it, or where there was nothing to commit."""
    code, seconds, interrupted = run_result
    problems = [problem for problem in problems if problem]
    unread = False
    try:
        after = git_state(checkout)
        commits = []
        if before['head'] and after['head'] and before['head'] != after['head']:
            commits = git(checkout, 'log', '--format=%h %s',
                          f'{before["head"]}..{after["head"]}').splitlines()
    except Stop as error:
        after, commits = {'branch': None, 'head': None, 'changed': None, 'contents': None}, None
        unread = True
        problems.append(('unreadable', f'the bridge could not read the checkout after the job '
                                       f'({error})'))
    if STOPS and not interrupted and not any(kind == 'stopped' for kind, _text in problems):
        # Told to stop after the agent ended, up to the reads just above
        # (Codex, on #142): the job ends stopped all the same,
        # so whoever stopped it knows it did not run to its end.
        agent = 'agy' if extra.get('agent') == 'agy' else 'Codex'
        problems.insert(0, ('stopped', f'stopped: the bridge was told to stop after {agent} '
                                       'ended'))
    if extra.get('not_done') and (
            any(kind in ('privacy-check', 'not-committed') for kind, _text in problems)
            or not str(extra.get('bridge_commit') or 'committed ').startswith('committed ')):
        # A write job whose words no privacy check passed, whatever kept
        # them from one, so nothing repeats them (Codex, before the pull
        # request).
        extra['not_done'] = kept = 'result.md alone says what it left undone'
        problems = [(kind, kept if kind == 'not-done' else text) for kind, text in problems]
    status = 'finished' if code == 0 else ('timed out' if code is None else f'failed (exit {code})')
    summary = {'status': status, 'exit_code': code, 'seconds': seconds,
               'branch': after['branch'], 'commits': commits,
               'changed_files': after['changed'], **extra,
               'left_running': LEFT_RUNNING.get(str(out)),
               'may_still_run': str(out) in MAY_STILL_RUN}
    # A checkout moved to another commit or branch changes files without
    # leaving a changed file or a new commit behind.
    moved = before['head'] != after['head'] or before['branch'] != after['branch']
    if extra.get('read_only') and not unread and (moved or after['changed'] != before['changed']
                                                  or after['contents'] != before['contents']):
        problems.insert(0, ('changed-read-only', 'changed files in a read-only job'))
    problems.sort(key=lambda problem: OUTCOMES.index(problem[0]))  # the worst first
    words = '; '.join(text for _outcome, text in problems)
    if words:
        summary['status'] = words if code == 0 else f'{status}; {words}'
    outcomes = [outcome for outcome, _text in problems]
    if interrupted:
        summary['status'] = ('stopped: the bridge was told to stop before the agent started'
                             if interrupted == 'not-started'
                             else 'stopped: the bridge was told to stop, and stopped the agent'
                             ) + (f'; {words}' if words else '')
        outcomes.append('stopped')
    elif code is None:
        outcomes.append('timed-out')
    elif code != 0:
        outcomes.append('failed')
    summary['outcome'] = min(outcomes, key=OUTCOMES.index) if outcomes else 'finished'
    summary['ok'] = summary['outcome'] == 'finished'
    text = json.dumps(summary, indent=2) + '\n'
    write_in(out, 'summary.json', text)
    write_in(out, 'done', summary['status'] + '\n')
    note_end(out, text)
    return summary


def end_record(folder):
    """Where the bridge keeps its own record that a job ended (CACHE/ended/):
    outside every job folder, where no agent's sandbox lets it write, since
    a write job's agent can write in its own job folder."""
    name = hashlib.sha256(str(Path(folder).resolve()).encode()).hexdigest()[:40]
    return Path(os.path.expanduser(CACHE)) / 'ended' / f'{name}.json'


READ_AT_ONCE = 1 << 20  # bytes of a file that is read a piece at a time


def read_regular(path, follow=False, each=None):
    """A plain file's bytes, or None (with each, none at all once each has
    been given every piece of them in turn): never read through a link unless
    follow, and never from a named pipe or a device, whose reading can
    wait for a writer that never comes (O_NONBLOCK) or never end. An agent
    can leave either where the bridge reads a file later: in an earlier
    job's folder, or in the checkout's own settings (Greptile and Codex,
    on #140)."""
    flags = os.O_RDONLY | os.O_NONBLOCK | (0 if follow else os.O_NOFOLLOW)
    try:
        handle = os.open(str(path), flags)
    except OSError:
        return None
    try:
        if not stat.S_ISREG(os.fstat(handle).st_mode):
            return None
        with os.fdopen(handle, 'rb', closefd=False) as file:
            if each is None:
                return file.read()
            for piece in iter(lambda: file.read(READ_AT_ONCE), b''):
                each(piece)
            return b''
    except OSError:
        return None
    finally:
        os.close(handle)


def digest_regular(path):
    """The digest of a plain file, read as read_regular reads one but a
    piece at a time, since a job can leave one of any size; or None."""
    summed = hashlib.sha256()
    return summed.hexdigest() if read_regular(path, each=summed.update) is not None else None


def read_unlinked(path):
    """A plain file's bytes, never read through a link, or None."""
    return read_regular(path)


def digest(data):
    return None if data is None else hashlib.sha256(data).hexdigest()


def note_end(out, text):
    """Record that the bridge itself wrote out's summary and final
    message: its folder and both files' hashes, of what the bridge wrote
    (WRITTEN), never of a later reading, which a command the bridge missed
    could have replaced (CodeRabbit, on #140); none for a final message it
    never wrote. A record that cannot be written leaves the job
    unconfirmed for `result` and `wait`, which say so; it never makes it
    look done."""
    try:
        path = end_record(out)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps({'folder': str(Path(out).resolve()),
                                    'summary_sha256': digest(text.encode()),
                                    'result_sha256': WRITTEN.get((str(out), 'result.md'))}))
    except OSError as error:
        say(f'agent-bridge: the record that this job ended could not be written ({error})',
            sys.stderr)


def write_command(out, command, cwd):
    write_in(out, 'command.json', json.dumps({'command': command, 'cwd': str(cwd)}, indent=2) + '\n')


FRONT_MATTER = ('model', 'effort', 'plugins', 'mcp', 'tools', 'sites')
APPLE_DOCS = 'developer.apple.com'  # the website every job may read
SITE = re.compile(r'^(?=.{1,253}\Z)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{0,61}[a-z0-9]\Z')
# Where this public repository is, for a job that must not see it, and where
# a command could push, for one whose commands reach what it may read.
GITHUB = ('github.com', 'githubusercontent.com', 'github.io')


def read_brief(path):
    """A brief's front matter and its job. The brief may open with lines
    between two `---` lines naming the model, the effort and (for Codex)
    the plugins, MCP servers and tools it needs:

        ---
        model: gpt-6.2-sol
        effort: high
        plugins: Product Design
        ---

    A brief longer than BRIEF_LIMIT is refused, never cut: an agent that
    gets part of a job does part of it and says it finished. Anything the
    bridge cannot read exactly is refused too."""
    raw = Path(os.path.expanduser(path)).read_bytes()
    if len(raw) > BRIEF_LIMIT:
        raise Stop(f'the brief is {len(raw):,} bytes, over the bridge\'s {BRIEF_LIMIT:,}: it is '
                   'never cut, so shorten it, split the job, or put long material in a file '
                   'in the checkout and name that file in the brief')
    try:
        text = raw.decode('utf-8')
    except UnicodeDecodeError as error:
        raise Stop(f'the brief is not UTF-8 text ({error})')
    front = {}
    if text.startswith('---\r\n'):  # saved with Windows line breaks (CodeRabbit, on #140)
        text = text.replace('\r\n', '\n')
    if text.startswith('---\n'):
        end = text.find('\n---\n', 3)
        if end < 0:
            raise Stop('the brief opens front matter with --- and never closes it')
        for line in text[4:end].splitlines():
            if not line.strip():
                continue
            key, colon, value = line.partition(':')
            key = key.strip().lower()
            if not colon or key not in FRONT_MATTER:
                raise Stop(f'the brief\'s front matter has a line the bridge does not know '
                           f'({line.strip()!r}); it knows {", ".join(FRONT_MATTER)}')
            if key in front:
                raise Stop(f'the brief\'s front matter names {key} twice')
            front[key] = value.strip()
        text = text[end + 5:]
    if not text.strip():
        raise Stop('the brief holds no job')
    return front, text


def brief_settings(args):
    """Read the brief, and settle the model, effort, plugins, MCP servers
    and tools from the command line and the brief's front matter. A value
    given both ways must agree."""
    front, args.job_text = read_brief(args.brief)
    for key in ('model', 'effort'):
        flag, given = getattr(args, key, None), front.get(key) or None
        if flag and given and flag != given:
            raise Stop(f'--{key} {flag} and the brief\'s "{key}: {given}" disagree')
        setattr(args, key, flag or given)
    named = sorted(set(getattr(args, 'mcp', None) or []))
    if 'mcp' in front:
        given = sorted({name.strip() for name in front['mcp'].split(',') if name.strip()})
        if named and named != given:
            raise Stop(f'--mcp {", ".join(named)} and the brief\'s "mcp: {front["mcp"]}" '
                       'disagree')
        named = given
    args.mcp = named
    for key in ('plugins', 'tools'):
        given = [name.strip() for name in front.get(key, '').split(',') if name.strip()]
        setattr(args, key, list(dict.fromkeys(given)))
    odd = [name for name in args.tools if name != IMAGES and not TOOL.match(name)]
    if odd:
        raise Stop(f'the brief\'s "tools:" names {", ".join(odd)}, which is not server/tool, '
                   f'server/* or {IMAGES}')
    args.sites = brief_sites(args, front.get('sites'))


def brief_sites(args, named):
    """The websites a job may read, from its brief's "sites:": each with
    all of its pages, and Apple's documentation beside them. None where
    the brief has no such line (named) and Codex's own web search stays as
    it is; an agy job, and a job in a room, then has Apple's documentation
    alone."""
    sites = []
    for name in (part.strip().lower() for part in (named or '').split(',')):
        if '://' in name or '/' in name:
            raise Stop(f'the brief\'s "sites:" names {name}: a job may read a whole website, so '
                       f'write only its name: {name.split("://")[-1].split("/")[0]}')
        if name and not SITE.match(name):
            raise Stop(f'the brief\'s "sites:" names {name}, which is not a website\'s name, such '
                       'as support.apple.com')
        sites += [name] if name else []
    if named is not None and not sites:  # never read as if no limit were asked for
        raise Stop('the brief\'s "sites:" names no website: name one, or leave the line out')
    room = getattr(args, 'room', None)
    shut = [site for site in sites if any(f'.{site}'.endswith(f'.{home}') for home in GITHUB)]
    if shut and (room or args.kind == 'agy'):
        raise Stop(f'{shut[0]} is GitHub, where this project is public: ' + (
            'a job in a room must not see it' if room else
            'agy\'s commands reach every website its job may read, so one could push there or '
            'write to it; read it yourself, or give the job to Codex, whose commands reach none'))
    if not sites and not room and args.kind != 'agy':
        return None
    return list(dict.fromkeys([APPLE_DOCS, *sites]))


def brief_text(args, folder, branch, write=WRITE, place=''):
    mode = write.format(branch=branch) if args.write else READ_ONLY
    return PREAMBLE.format(folder=folder, mode=mode, place=place) + args.job_text.strip() + '\n'


def run_quiet(command, seconds=PREFLIGHT_SECONDS, cwd=None):
    """Run one of an agent's own commands that asks, never acts (sign-in,
    models, usage, servers), without the thread's tokens, stdin closed. A
    stop ends it at once (child_run): only a job's checks, and `status`,
    ask these."""
    try:
        return child_run(command, timeout=seconds, env=plain_environment(),
                         cwd=str(cwd) if cwd else None)
    except FileNotFoundError:
        raise Stop(f'{command[0]} is not installed (not on PATH)')
    except subprocess.TimeoutExpired:
        raise Stop(f'`{" ".join(command[:3])}` did not answer in {seconds} s')
    except OSError as error:
        raise Stop(f'`{" ".join(command[:3])}` could not run ({error})')


def first_line(text):
    return next((line.strip() for line in text.splitlines() if line.strip()), '')


def home_path(path):
    """A path for summary.json with the home folder written ~."""
    text, home = str(path), os.path.expanduser('~')
    return '~' + text[len(home):] if text == home or text.startswith(home + os.sep) else text


# Codex -----------------------------------------------------------------------


def codex_signed_in():
    said = run_quiet(['codex', 'login', 'status'])
    words = (said.stdout + said.stderr).strip()
    if said.returncode != 0 or 'logged in' not in words.lower() or 'not logged in' in words.lower():
        raise Stop(f'Codex is not signed in ({first_line(words) or "no answer"}): sign in with '
                   '`codex login` in Terminal on the Mac, then hand the job off again')


def codex_limits():
    """Codex's usage limits as the newest session record on this Mac left
    them, with that record's time: (time, rate_limits), or None. Codex
    reports its limits only inside a session, so they are as of the last
    Codex session here, whoever started it; a session just begun may have
    none yet, so the newest few are read."""
    base = Path(os.path.expanduser(CODEX_SESSIONS))
    try:
        paths = sorted(base.glob('*/*/*/rollout-*.jsonl'), key=lambda path: path.stat().st_mtime)
    except OSError:
        return None
    for path in reversed(paths[-5:]):
        found = None
        for line in read_answer(path).splitlines():
            try:
                event = json.loads(line)
            except ValueError:
                continue
            payload = event.get('payload') if isinstance(event, dict) else None
            if (isinstance(payload, dict) and payload.get('type') == 'token_count'
                    and isinstance(payload.get('rate_limits'), dict)):
                found = (str(event.get('timestamp') or 'an unknown time'), payload['rate_limits'])
        if found:
            return found
    return None


def codex_windows(limits):
    """Each of Codex's limit windows in its rate_limits: (name, window)."""
    for key in ('primary', 'secondary'):
        window = limits.get(key)
        if isinstance(window, dict):
            minutes = window.get('window_minutes')
            yield ({300: '5-hour', 10080: 'weekly'}.get(minutes, f'{minutes}-minute'), window)


def utc_text(seconds):
    return (datetime.datetime.fromtimestamp(seconds, datetime.timezone.utc)
            .strftime('%Y-%m-%d %H:%M UTC'))


def codex_quota_problem(limits, now):
    """Why Codex has no quota left at now (seconds since 1970), from its
    rate_limits, or None: a limit reached that has not reset since."""
    windows = [window for _name, window in codex_windows(limits)]
    full = [window for window in windows if (window.get('used_percent') or 0) >= 100]
    if not full and not limits.get('rate_limit_reached_type'):
        return None
    resets = [window.get('resets_at') for window in full or windows
              if isinstance(window.get('resets_at'), (int, float))]
    if resets and max(resets) <= now:
        return None  # reset since that session
    when = f'it resets {utc_text(max(resets))}' if resets else 'Codex did not record when it resets'
    return (f'Codex\'s usage limit was reached ({when}): wait for the reset, or hand the job to '
            'agy')


def codex_models():
    """Codex's model catalog as it is now: slug -> its entry."""
    said = run_quiet(['codex', 'debug', 'models'])
    try:
        models = json.loads(said.stdout)['models']
        return {model['slug']: model for model in models
                if isinstance(model, dict) and isinstance(model.get('slug'), str)}
    except (ValueError, KeyError, TypeError):
        raise Stop(f'could not read Codex\'s models (`codex debug models`, exit '
                   f'{said.returncode}): {first_line(said.stderr)}')


def codex_levels(entry):
    return [level.get('effort') if isinstance(level, dict) else level
            for level in entry.get('supported_reasoning_levels') or []]


def choose_codex_model(args):
    """The model and effort for a Codex job: ones Codex offers now. With no
    effort named, the model's own default from the catalog, never the
    owner's setting for their own sessions."""
    models = codex_models()
    offered = sorted(slug for slug, entry in models.items() if entry.get('visibility') == 'list')
    if not args.model:
        raise Stop('name the model for this Codex job (--model, or "model:" in the brief\'s '
                   f'front matter); Codex offers {", ".join(offered)}')
    if args.model not in offered:
        raise Stop(f'Codex does not offer {args.model!r} now; it offers {", ".join(offered)}')
    levels = codex_levels(models[args.model])
    effort = args.effort or models[args.model].get('default_reasoning_level')
    if effort not in levels:
        raise Stop(f'{args.model} does not take effort {effort!r}; it takes {", ".join(levels)}')
    return args.model, effort, levels


def codex_servers(args, checkout=None, named=True):
    """The MCP servers Codex would start in checkout from its settings,
    which a job turns off unless its brief names them (CODEX_OFF already
    turns off the ones apps and plugins bring). Asked in the checkout the
    job runs in, whose own settings can add servers; with named False,
    the servers the brief names are looked for later, in the checkout the
    job runs in (CodeRabbit, on #140). By name, the command each is started
    with, or '' for one on the web."""
    off = [part for feature in ('apps', 'plugins') for part in ('--disable', feature)]
    said = run_quiet(['codex', *off, 'mcp', 'list', '--json'], cwd=checkout)
    try:
        if said.returncode != 0:  # a list that parses may still leave servers out (Copilot, on #140)
            raise ValueError(said.returncode)
        names = {}
        for server in json.loads(said.stdout):
            start = server.get('transport') or {}
            names[server.get('name')] = ' '.join(
                map(str, [start.get('command') or '', *(start.get('args') or [])]))
    except (ValueError, TypeError, AttributeError):
        raise Stop(f'could not read Codex\'s MCP servers (`codex mcp list --json`, exit '
                   f'{said.returncode}): {first_line(said.stderr)}')
    odd = [str(name) for name in names if not SERVER.match(str(name))]
    if odd:
        raise Stop(f'Codex has an MCP server whose name the bridge cannot turn off safely '
                   f'({", ".join(odd)})')
    unknown = [name for name in args.mcp if name not in names] if named else []
    if unknown:
        raise Stop(f'the brief names MCP servers Codex does not have ({", ".join(unknown)}); it '
                   f'has {", ".join(names) or "none"}')
    return names


def plain_name(name):
    """A plugin's name as a brief may write it: small letters, and one dash
    for whatever stands between its words ("Product Design" is
    product-design)."""
    return re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')


class CodexServer:
    """Codex's own app server (`codex app-server`, what its apps talk to),
    started with a job's switches for a few questions and ended with them.
    The bridge asks it, not `codex plugin list`, which never answered on
    the owner's Mac, where the server did at once (2026-12-30); and one
    server answers for plugins and MCP servers alike. Each question is one
    line of JSON on its stdin, and it goes on only while stdin is open, so
    it is asked and read in turn, never handed its questions whole
    (child_run). It gives way to a stop as child_run does."""

    def __init__(self, checkout, switches=()):
        self.command = ['codex', 'app-server', *switches]
        self.checkout, self.child, self.asked, self.left = checkout, None, 0, b''

    def __enter__(self):
        stop_point()
        try:
            self.child = subprocess.Popen(
                self.command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL, env=plain_environment(),
                cwd=str(self.checkout) if self.checkout else None, start_new_session=True)
        except OSError as error:
            raise Stop(f'`codex app-server` could not run ({error})')
        try:
            self.ask('initialize', {
                'clientInfo': {'name': 'brickson-agent-bridge', 'title': None, 'version': '1'},
                'capabilities': {'experimentalApi': True}})
            self.send({'method': 'initialized'})
        except BaseException:
            self.__exit__()
            raise
        return self

    def __exit__(self, *_error):
        """Its stdin closed, it ends by itself; what is left of it, or of
        the MCP servers it started, does not outlive the questions."""
        try:
            self.child.stdin.close()
        except OSError:  # it had ended already
            pass
        deadline = time.monotonic() + 5
        while self.child.poll() is None and time.monotonic() < deadline and not STOPS:
            time.sleep(STOP_SLICE / 4)
        end_group(self.child, grace=5)
        self.child.stdout.close()

    def send(self, message):
        try:
            self.child.stdin.write(json.dumps(message).encode() + b'\n')
            self.child.stdin.flush()
        except OSError as error:
            raise Stop(f'`codex app-server` ended before it was asked {message["method"]} '
                       f'({error})')

    def ask(self, method, params, seconds=PREFLIGHT_SECONDS):
        """What it answers to method, or Stop."""
        self.asked += 1
        self.send({'id': self.asked, 'method': method, 'params': params})
        deadline = time.monotonic() + seconds
        while True:
            line, newline, rest = self.left.partition(b'\n')
            if newline:
                self.left = rest
                try:
                    said = json.loads(line)
                except ValueError:
                    continue
                # News, and questions of its own, carry a method.
                if not isinstance(said, dict) or 'method' in said or said.get('id') != self.asked:
                    continue
                if isinstance(said.get('result'), dict):
                    return said['result']
                error = said.get('error') if isinstance(said.get('error'), dict) else {}
                raise Stop(f'`codex app-server` could not answer {method}: '
                           f'{first_line(str(error.get("message") or "no reason given"))[:300]}')
            stop_point()
            if time.monotonic() >= deadline:
                raise Stop(f'`codex app-server` did not answer {method} in {seconds} s')
            if select.select([self.child.stdout], [], [], STOP_SLICE)[0]:
                more = os.read(self.child.stdout.fileno(), 65536)
                if not more:
                    raise Stop(f'`codex app-server` ended without answering {method}')
                self.left += more


def odd_answer(method):
    return Stop(f'`codex app-server` answered {method} in a form the bridge does not know, so '
                'this version of Codex needs a change to the bridge')


def codex_installed(server):
    """Codex's installed plugins, by id: whether each is on, with the
    server's switches, the name Codex shows for it (its own can be a
    number), and how `plugin/read` is asked about it."""
    found = {}
    try:
        for market in server.ask('plugin/installed', {'cwds': [str(server.checkout)]})[
                'marketplaces']:
            for plugin in market['plugins']:
                if not plugin['installed']:
                    continue
                shown = (plugin.get('interface') or {}).get('displayName')
                name, on, own = plugin['id'], plugin['enabled'], plugin['name']
                if not isinstance(name, str) or not isinstance(on, bool):
                    raise TypeError
                found[name] = (on, shown if isinstance(shown, str) else own, (
                    {'marketplacePath': market['path'], 'pluginName': own} if market.get('path')
                    else {'remoteMarketplaceName': market['name'],
                          'pluginName': plugin.get('remotePluginId') or own}))
    except (TypeError, KeyError, AttributeError):
        raise odd_answer('plugin/installed')
    return found


def codex_plugin_brings(server, where):
    """The connected apps one plugin brings, by id, with the name each
    shows, and the names of its MCP servers, none of which is started to
    say so (where, from codex_installed)."""
    try:
        plugin = server.ask('plugin/read', where)['plugin']
        return ({app['id']: str(app.get('name') or app['id']) for app in plugin['apps'] or []},
                [str(name) for name in plugin['mcpServers'] or []])
    except (TypeError, KeyError, AttributeError):
        raise odd_answer('plugin/read')


def room_takes_no(servers):
    """Stop where a job in a room (Room) would have these MCP servers."""
    if servers:
        raise Stop(f'a room takes no MCP server ({", ".join(servers)}): one runs on this Mac, '
                   'outside the room\'s wall, and could read for the job what the room keeps '
                   'from it. A plugin\'s skills and connected apps are what a room can have')


def codex_apps(server):
    """Every app the owner connected to Codex, by id: whether it is on and
    whether its tools can be called, with the server's switches. Its list
    of MCP servers cannot say: that one names every connected app's tools
    whatever the switches say (codex-cli 0.180.0)."""
    try:
        found = {app['id']: (app['enabled'], app['callable']) for app in server.ask(
            'app/installed', {'forceRefresh': True})['apps']}
        if not all(isinstance(answer, bool) for app in found.values() for answer in app):
            raise TypeError
    except (TypeError, KeyError, AttributeError):
        raise odd_answer('app/installed')
    odd = [str(app) for app in found if not APP_ID.match(str(app))]
    if odd:
        raise Stop(f'Codex has a connected app whose id the bridge cannot switch safely '
                   f'({", ".join(odd)})')
    return found


def app_name(shown):
    """A connected app's name as Codex's tool groups and the bridge write
    it: `Google Drive` is google_drive (codex-cli 0.180.0)."""
    return re.sub(r'[^a-z0-9]', '_', shown.lower()).strip('_')


def app_tool(tool):
    """A connected app's tool as a brief names it: `save` for the tool
    whose own name is `mobbin.save`."""
    return tool.split('.', 1)[-1]


def codex_offered(server):
    """What Codex starts with the server's switches: its MCP servers, by
    name, each with the plugin it belongs to (None for one in Codex's own
    settings), why it gave no tools (or None) and its tools' names; and
    every connected app's name and its tools' own names, by the app's id.
    A server switched off is listed all the same, with no tools."""
    servers, apps, cursor = {}, {}, None
    try:
        while True:
            page = server.ask('mcpServerStatus/list',
                              {'detail': 'toolsAndAuthOnly', 'cursor': cursor})
            for entry in page['data']:
                if entry['name'] != APPS_SERVER:
                    servers[entry['name']] = (entry.get('pluginId'), entry.get('toolsError'),
                                              sorted(entry['tools']))
                    continue
                for tool, about in sorted(entry['tools'].items()):
                    meta = about['_meta']
                    apps.setdefault(meta['connector_id'],
                                    (app_name(meta['connector_name']), []))[1].append(tool)
            cursor = page.get('nextCursor')
            if not cursor:
                return servers, apps
    except (TypeError, KeyError, AttributeError):
        raise odd_answer('mcpServerStatus/list')


def codex_hooks(server, wanted):
    """The hooks Codex would run in the server's folder, or could, that
    wanted (a test of one) picks, as Codex lists each one: whose it is,
    where it is kept, what it runs and whether it is on and trusted, with
    a hash."""
    try:
        return sorted((hook for folder in server.ask(
            'hooks/list', {'cwds': [str(server.checkout)]})['data']
            for hook in folder['hooks'] if wanted(hook)), key=json.dumps)
    except (TypeError, KeyError, AttributeError):
        raise odd_answer('hooks/list')


def settings_table(value):
    """A table of Codex's settings, empty where they say nothing."""
    if value is not None and not isinstance(value, dict):
        raise odd_answer('config/read')
    return value or {}


def codex_settings(server):
    """The settings Codex has with the server's switches: the owner's, a
    checkout's own and the switches, merged into one."""
    return settings_table(server.ask('config/read', {
        'cwd': str(server.checkout) if server.checkout else None,
        'includeLayers': False, 'excludeOrigins': True}).get('config'))


def codex_leave(settings, home):
    """What Codex's settings say may run without asking of one server or
    connected app (home, the path of its table): its default, each of its
    tools' by name, and, for an app, each of its connections' by id; None
    where they name one and say nothing of it."""
    for part in home:
        settings = settings_table(settings.get(part))
    return (settings.get('default_tools_approval_mode'),
            {tool: settings_table(about).get('approval_mode')
             for tool, about in settings_table(settings.get('tools')).items()},
            {link: settings_table(about).get('default_tools_approval_mode')
             for link, about in settings_table(settings.get('links')).items()})


def codex_named_plugins(args, installed):
    """The ids of the plugins the brief names, each looked for among the
    ones installed in Codex, by its id or one of its names."""
    odd = [name for name in sorted(installed) if not PLUGIN.match(name)]
    if odd:
        raise Stop(f'Codex has a plugin whose name the bridge cannot switch safely '
                   f'({", ".join(odd)})')
    found = []
    for name in args.plugins:
        matches = [name] if name in installed else [
            plugin for plugin, (_on, shown, _where) in sorted(installed.items())
            if plain_name(name) in (plain_name(plugin.split('@')[0]), plain_name(shown))]
        if len(matches) != 1:
            raise Stop(f'the brief names the plugin {name!r}, '
                       + (f'which more than one of Codex\'s could be: name one of '
                          f'{", ".join(matches)}' if matches else
                          f'which Codex does not have; it has {", ".join(sorted(installed)) or "none"}'
                          '. A new one is the owner\'s to add in Codex'))
        # Codex's record names a plugin without its shop, so it could not say
        # which of two had loaded.
        for plugin in (one for one in matches if one not in found):
            short = plugin.split('@')[0]
            if short in [one.split('@')[0] for one in found]:
                raise Stop(f'the brief names two plugins called {short} ('
                           + ', '.join([one for one in found if one.split('@')[0] == short]
                                       + [plugin])
                           + '), and Codex\'s record of a job cannot say which of them loaded: '
                           'name one')
            found.append(plugin)
    return found


def codex_plugin_switches(named, installed):
    """Codex's switches for its plugins: all off as a whole where a job
    names none, or each installed one on or off by its own name."""
    if not named:
        return ['--disable', 'plugins']
    # The default is for one that is installed between the bridge's look
    # and the job; it leaves an installed one on (codex-cli 0.180.0).
    switches = ['--enable', 'plugins', '-c', 'plugins._default.enabled=false']
    for plugin in installed:
        state = 'true' if plugin in named else 'false'
        switches += ['-c', f'plugins.{plugin}.enabled={state}']
    return switches


# The program that builds and tests the app for an agent, and what it is told
# for a job alone: to send its maker no error report, to keep the
# Simulator's window closed, and to keep no defaults of its own, without
# which it leaves a build folder named in a call out (MobileBuildMCP 2.7.1).
BUILD_SERVER = 'mobilebuildmcp'
BUILD_SERVER_TOLD = {'MOBILEBUILDMCP_SENTRY_DISABLED': 'true', 'SENTRY_DISABLED': 'true',
                     'MOBILEBUILDMCP_HEADLESS_LAUNCH': '1',
                     'MOBILEBUILDMCP_DISABLE_SESSION_DEFAULTS': 'true'}


class CodexTools:
    """What decides which tools one Codex job has: the MCP servers Codex's
    own settings start, each with its command (servers), its installed
    plugins (installed), the ones on for the job, each with the names of the
    MCP servers and connected apps it brings (plugins), every app connected
    to Codex, by id, and whether it is on for the job (apps), and, for each
    name of one that is, its id and its tools' own names (connected). For each server
    and app of the job, the own names of the tools Codex offers or its
    settings name (known), and the connections those name (links). The
    hooks the job's plugins bring (hooks), as Codex lists them."""

    def __init__(self, servers, installed=(), plugins=(), apps=()):
        self.servers, self.installed = servers, installed
        self.plugins = {plugin: [] for plugin in plugins}
        self.apps, self.connected = dict(apps), {}
        self.known, self.links, self.hooks = {}, {}, []

    def on(self, args):
        """The MCP servers and connected apps on for the job, by name: the
        servers its brief names, and what its plugins bring."""
        return list(dict.fromkeys([*args.mcp, *(name for names in self.plugins.values()
                                                for name in names)]))

    def servers_on(self, args):
        return [name for name in self.on(args) if name not in self.connected]

    def builders(self, args):
        """The servers of the job that build the app (BUILD_SERVER), by the
        program they start, whatever the settings call them."""
        return [name for name in args.mcp if BUILD_SERVER in self.servers.get(name, '')]

    def group(self, name):
        """The group a session's record lists name's tools under."""
        return f'mcp__{APPS_SERVER}__{name}' if name in self.connected else f'mcp__{name}'

    def homes(self, args):
        """Where Codex's settings keep each server and app of the job."""
        homes = {name: ('mcp_servers', name) for name in args.mcp}
        for plugin, names in self.plugins.items():
            homes.update({name: ('plugins', plugin, 'mcp_servers', name) for name in names})
        homes.update({name: ('apps', app) for name, (app, _own) in self.connected.items()})
        return homes


def codex_tools(args, checkout=None, named=True):
    """A Codex job's CodexTools, read from Codex's own lists in the
    checkout the job runs in, or Stop where the brief names a server, a
    plugin or a tool Codex does not have; with named False, what the brief
    names is looked for later, in the checkout the job runs in. A job in a
    room is refused before anything starts a server it cannot have.

    A plugin switched off in Codex is switched on for this job alone, and
    every other installed one off by its own name; so is each connected
    app a plugin of the job brings. Codex takes a switch it does not
    understand without a word, so nothing is believed but what a Codex
    started with the job's switches says it has: exactly these plugins and
    apps, no MCP server but theirs and the ones the brief names, and leave
    to change something for no tool but the ones it names (codex_held)."""
    room = getattr(args, 'room', None) is not None
    if room:
        room_takes_no(args.mcp)
    servers = codex_servers(args, checkout, named=named)
    tools = CodexTools(servers)
    if not named:
        return tools
    if not (args.plugins or args.mcp or server_tools(args)):
        if args.sites:  # asked for its settings alone: asking for its tools starts its servers
            with CodexServer(checkout, codex_tool_set(args, tools)) as server:
                codex_search_held(args, codex_settings(server))
        return tools
    brings, every = {}, {}
    if args.plugins:
        with CodexServer(checkout, [*codex_features_off(apps=True), '--enable', 'plugins']) as server:
            installed = codex_installed(server)
            read = {plugin: codex_plugin_brings(server, installed[plugin][2])
                    for plugin in codex_named_plugins(args, installed)}
            if room:
                room_takes_no([name for _apps, names in read.values() for name in names])
            brings = {plugin: apps for plugin, (apps, _servers) in read.items()}
            if any(brings.values()):
                every = codex_apps(server)
        wanted = {app for apps in brings.values() for app in apps}
        tools = CodexTools(servers, sorted(installed), brings,
                           {app: app in wanted for app in sorted(every)})
    with CodexServer(checkout, codex_tool_set(args, tools)) as server:
        on = [name for name, (state, *_about) in codex_installed(server).items()
              if state] if args.plugins else []
        usable = codex_apps(server) if tools.apps else {}
        offered, apps = codex_offered(server)
        settings = codex_settings(server)
        tools.hooks = codex_hooks(server, lambda hook: hook['pluginId'] in tools.plugins) \
            if tools.plugins else []
    codex_search_held(args, settings)
    for plugin, brought in brings.items():
        for app, shown in brought.items():
            if app not in tools.apps or not usable.get(app, (False, False))[1]:
                raise Stop(f'the plugin {plugin} works through the app {shown}, which Codex is '
                           'not connected to: the owner connects it in the Codex app, under '
                           'the plugin')
    # One that is switched off is listed too, with no tools.
    others = [name for name, (plugin, _error, has) in offered.items()
              if has and plugin not in tools.plugins and name not in args.mcp]
    others += [app for app, (state, _callable) in usable.items() if state != tools.apps.get(app)]
    if sorted(on) != sorted(tools.plugins) or others:
        raise Stop('Codex did not take the bridge\'s switches: with them it says '
                   f'{", ".join(sorted(on) + others) or "no plugin"} would be on, not '
                   f'{", ".join([*tools.plugins, *args.mcp]) or "nothing"}, so this version of '
                   'Codex needs a change to the bridge')
    for name, (plugin, error, has) in sorted(offered.items()):
        if plugin not in tools.plugins and name not in args.mcp:
            continue
        if not SERVER.match(name):
            raise Stop(f'the plugin {plugin} brings an MCP server whose name the bridge cannot '
                       f'carry ({name})')
        if error:
            raise Stop(f'Codex cannot start the MCP server {name} the job needs: '
                       f'{first_line(str(error))[:300]}')
        if not has:
            raise Stop(f'Codex says the MCP server {name} has no tools, so the job would run '
                       'without it: in Codex it is switched off or not signed in, or it is broken')
        if plugin in tools.plugins:
            tools.plugins[plugin].append(name)
    for plugin, brought in brings.items():
        for app, shown in brought.items():
            name, has = apps.get(app, (app_name(shown), []))
            if name in offered and offered[name][2] or tools.connected.get(name, (app,))[0] != app:
                raise Stop(f'the job would have two things named {name}, so what one may do '
                           'cannot be told from the other: name one of them')
            tools.connected[name] = (app, has)
            tools.plugins[plugin].append(name)
    has = {name: offered[name][2] if name in offered else [] for name in tools.servers_on(args)}
    has.update({name: sorted(map(app_tool, own)) for name, (_app, own) in tools.connected.items()})
    for server, names in codex_allowed(args, tools).items():
        for tool in names:
            if tool != '*' and tool not in has[server]:
                raise Stop(f'the brief lets the job use {server}/{tool}, but {server} has no tool '
                           f'{tool}; it has {", ".join(has[server]) or "none"}')
    for name, home in tools.homes(args).items():
        _default, kept, links = codex_leave(settings, home)
        own = tools.connected[name][1] if name in tools.connected else has[name]
        tools.known[name], tools.links[name] = sorted({*own, *kept}), sorted(links)
    if tools.homes(args):
        with CodexServer(checkout, [*codex_tool_set(args, tools),
                                    *codex_tool_switches(args, tools)]) as server:
            codex_held(args, tools, codex_settings(server))
    return tools


def server_tools(args):
    """The tools the brief names that are an MCP server's or an app's."""
    return [name for name in args.tools if name != IMAGES]


def tool_home(named, servers, nicknames=()):
    """The one of the job's servers and apps that a tool the brief names
    (server/tool) belongs to: the one of exactly that name, or else the
    only one a person could mean by it (plain_name), by its own name or by
    a nickname (nicknames, each with its server); Stop where there is none
    or more than one, so what one was given never goes to another."""
    server = named.split('/')[0]
    if server in servers:
        return server
    found = sorted({name for name in servers if plain_name(name) == plain_name(server)}
                   | {name for nickname, name in nicknames
                      if plain_name(nickname) == plain_name(server)})
    if len(found) > 1:
        raise Stop(f'the brief lets the job use {named}, which could be more than one of the '
                   f'job\'s: name {" or ".join(found)}')
    if not found:
        raise Stop(f'the brief lets the job use {named}, but the job has no MCP server or '
                   f'app {server}; it has {", ".join(sorted(servers)) or "none"}')
    return found[0]


def codex_allowed(args, tools):
    """The tools the brief lets the job use, by the server or connected
    app of the job each belongs to."""
    allowed = {}
    for named in server_tools(args):
        allowed.setdefault(tool_home(named, tools.on(args)), []).append(named.split('/')[1])
    return allowed


def codex_place(args, tools, room=False):
    """What the brief's preamble says a Codex job has beyond its sandbox."""
    def named(what, names):
        return f'only these {what}: {", ".join(names)}' if names else f'no {what}'
    images = IMAGES in args.tools
    words = '; '.join((named('plugins', list(tools.plugins)),
                       named('connected apps', list(tools.connected)),
                       named('MCP servers', tools.servers_on(args)),
                       'a picture maker' if images else 'no picture maker'))
    allowed = ', '.join(server_tools(args)) or 'none that changes anything'
    pictures = ROOM_PICTURES_KEPT.format(pictures=ROOM_PICTURES) if room else PICTURES_KEPT
    return ((ROOM_PLACE.format(tools=words, sites=', '.join(args.sites)) if room
             else CODEX_PLACE.format(tools=words) + (
                 CODEX_SITES.format(sites=', '.join(args.sites)) if args.sites else ''))
            + ''.join(CODEX_BUILDS.format(server=name) for name in tools.builders(args))
            + (CODEX_TOOLS_REFUSED.format(allowed=allowed) + SERVICE_NOTICES
               if tools.on(args) else '')
            + (pictures if images else ''))


def codex_features_off(images=False, apps=False):
    """Codex's switches for its features: every one in CODEX_OFF off, but
    its picture maker and its connected apps where a job has them."""
    on = {'image_generation': images, 'apps': apps}
    return [part for feature in CODEX_OFF
            for part in ('--enable' if on.get(feature) else '--disable', feature)]


def codex_tool_set(args, tools):
    """Codex's switches for what a job has: every feature in CODEX_OFF,
    and every plugin, connected app and MCP server that is not the job's,
    off. One of the job's is switched on, whatever Codex's own settings
    say: the brief asked for it."""
    switches = codex_features_off(IMAGES in args.tools, any(tools.apps.values()))
    switches += codex_plugin_switches(tools.plugins, tools.installed)
    if any(tools.apps.values()):
        switches += ['-c', 'apps._default.enabled=false']
        for app, on in tools.apps.items():
            switches += ['-c', f'apps.{app}.enabled={"true" if on else "false"}']
    for name in tools.servers:
        switches += ['-c', f'mcp_servers.{name}.enabled={"true" if name in args.mcp else "false"}']
    for home, value in codex_builder_told(args, tools).items():
        switches += ['-c', f'{".".join(home)}={json.dumps(value)}']
    if args.sites:
        switches += ['-c', 'web_search="live"',
                     '-c', f'tools.web_search.allowed_domains={json.dumps(args.sites)}']
    elif args.sites is not None:  # none at all, where None is Codex's own search as it is
        switches += ['-c', 'web_search="disabled"']
    return switches


def codex_builder_told(args, tools):
    """What each build server of the job is told (BUILD_SERVER_TOLD), and
    how long Codex waits for a call of it, each by where Codex's settings
    keep it: as long as the job may take, over the minute a build takes
    longer than (codex-cli 0.180.0). What the owner's settings tell it
    besides stays."""
    told = {}
    for name in tools.builders(args):
        told.update({('mcp_servers', name, 'env', variable): value
                     for variable, value in BUILD_SERVER_TOLD.items()})
        told['mcp_servers', name, 'tool_timeout_sec'] = round(args.timeout * 60)
    return told


def codex_search_held(args, settings):
    """Stop unless settings, from a Codex started with the job's switches,
    say its web search answers from the job's websites alone (args.sites;
    None leaves it as it is)."""
    search = settings_table(settings_table(settings.get('tools')).get('web_search'))
    if args.sites and (settings.get('web_search') != 'live'
                       or search.get('allowed_domains') != args.sites):
        raise Stop('Codex did not take the bridge\'s switches for the job\'s web search, so it '
                   'might answer from the whole web: this version of Codex needs a change to the '
                   'bridge')


def codex_modes(args, tools):
    """What may run without asking in the job, for each of its servers and
    apps by name, in codex_leave's three parts: `approve` for the tools
    its brief names, or for all of them, and `writes` for every other.
    Left to itself with nobody to approve a call, Codex refuses a tool that
    may destroy something and one that says nothing of itself, and runs one
    that changes something but calls itself harmless; `writes` refuses all
    three (codex-cli 0.180.0)."""
    allowed, modes = codex_allowed(args, tools), {}
    for name in tools.homes(args):
        may = allowed.get(name, [])
        rest = 'approve' if '*' in may else 'writes'
        # A connected app's tool is named in a brief without the app's own name.
        called = app_tool if name in tools.connected else str
        modes[name] = (rest, {tool: 'approve' if called(tool) in may else rest
                              for tool in tools.known.get(name, [])},
                       {link: rest for link in tools.links.get(name, [])})
    return modes


def codex_tool_switches(args, tools):
    """Codex's switches that hold a job to the tools that only read and the
    ones its brief names (codex_modes). Every tool Codex offers or its
    settings name is named, not the brief's alone: Codex merges a switch
    into its settings and never puts it in their place, so a tool the owner
    once allowed for good would keep that leave in a job (codex-cli
    0.180.0)."""
    def table(setting, modes):
        odd = [name for name in modes if not name.isprintable()]
        if odd:
            raise Stop(f'Codex has a tool whose name the bridge cannot carry ({odd[0]!r})')
        # Written as TOML, whose quoted keys take what JSON's do.
        return '{' + ','.join(f'{json.dumps(name, ensure_ascii=False)}={{{setting}="{mode}"}}'
                              for name, mode in modes.items()) + '}'
    homes, switches = tools.homes(args), []
    for name, (default, own, links) in codex_modes(args, tools).items():
        home = '.'.join(homes[name])
        switches += ['-c', f'{home}.default_tools_approval_mode="{default}"']
        if own:
            switches += ['-c', f'{home}.tools={table("approval_mode", own)}']
        if links:
            switches += ['-c', f'{home}.links={table("default_tools_approval_mode", links)}']
    return switches


def codex_held(args, tools, settings):
    """Stop unless settings, from a Codex started with all of the job's
    switches, say of every server, app, tool and connection of the job what
    codex_modes does, and of its build server what codex_builder_told does:
    what Codex is told and what it goes by are two things."""
    for home, value in codex_builder_told(args, tools).items():
        found = settings
        for part in home:
            found = settings_table(found).get(part)
        if found != value:
            raise Stop(f'Codex did not take the bridge\'s switches: with them {home[-1]} of '
                       f'{home[1]} is {found or "not set"}, not {value}; this version of Codex '
                       'needs a change to the bridge')
    odd = []
    for name, home in tools.homes(args).items():
        default, own, links = codex_modes(args, tools)[name]
        found = codex_leave(settings, home)
        pairs = [(f"{name}'s default", found[0], default)]
        pairs += [(f'{name}/{tool}', found[1].get(tool), own.get(tool, default))
                  for tool in sorted({*own, *found[1]})]
        pairs += [(f"{name}'s connection {link}", found[2].get(link), links.get(link, default))
                  for link in sorted({*links, *found[2]})]
        odd += [f'{what} is {mode or "not set"}, not {wanted}' for what, mode, wanted in pairs
                if mode != wanted]
    if odd:
        raise Stop(f'Codex did not take the bridge\'s switches: with them {"; ".join(odd[:4])}, '
                   'so a tool the brief does not name could run; this version of Codex needs a '
                   'change to the bridge')


def codex_home_problem():
    """Why the bridge hands Codex no job with the Codex folder named where
    it was started, or None. With CODEX_HOME set, Codex reads its settings
    and keeps its session records there, and the bridge reads them in
    ~/.codex alone, so it refuses another folder rather than check one
    place while Codex runs from another (Greptile and Graphify, on #140)."""
    named = os.environ.get('CODEX_HOME')
    if not named:
        return None
    if Path(named).expanduser().resolve() == Path(os.path.expanduser('~/.codex')).resolve():
        return None
    return (f'CODEX_HOME is set ({home_path(Path(named).expanduser())}), where Codex would read '
            'its settings and keep its records, and the bridge reads them in ~/.codex alone; '
            'start the bridge without CODEX_HOME')


def codex_preflight(args, checkout):
    """Everything a Codex job needs, checked before anything is made."""
    problem = codex_home_problem()
    if problem:
        raise Stop(problem)
    codex_signed_in()
    limits = codex_limits()
    problem = codex_quota_problem(limits[1], time.time()) if limits else None
    if problem:
        raise Stop(problem)
    model, effort, levels = choose_codex_model(args)
    # The guard, and Codex's own hook check, are asked once the job's clean
    # copy of the guard is registered (codex_guard_checks), never here,
    # where they would run the checkout's own guard code outside any
    # sandbox. A write job's agent works only at the latest origin/main,
    # whose settings name its servers (Codex's security review, on #140):
    # they are asked there (codex_checks_where_it_runs).
    codex_hook_adapter()
    write = getattr(args, 'write', False)
    return model, effort, codex_tools(args, checkout, named=not write), levels[0]


def codex_hook_adapter():
    """The installed adapter Codex's guard hook runs, or Stop."""
    adapter = codex_guard_adapter()
    if adapter is None:
        raise Stop(f'Codex\'s guard hook is not in ~/.codex/hooks.json (a PreToolUse hook for '
                   f'every tool running {CODEX_ADAPTER}); every job needs it '
                   '(docs/log/2026-11-08-codex-antigravity-setup.md)')
    return adapter


def codex_guard_answers(checkout):
    """Stop unless Codex's guard hook is installed and the guard, asked
    directly in checkout as the hook asks it, refuses CANARY by its rule.
    Asked only once the hook is seen to run the clean copy registered for
    checkout (codex_hook_runs_copy), never the checkout's own code."""
    problem = guard_refuses(codex_hook_command(codex_hook_adapter()), 'codex', checkout)
    if problem:
        raise Stop(f'Codex\'s guard hook: {problem}')


def codex_checks_where_it_runs(args, checkout, model, lowest, setup):
    """The checks a write job makes in its checkout once it is at the
    latest origin/main, and nowhere before (codex_preflight): Codex reads
    that checkout's own settings, which can add servers or change how it
    runs its hook, and its hook runs the guard code of that commit, which a
    kept pass of the hook check does not cover (Greptile and cubic, on
    #140). Returns the job's tools, its wall (codex_job_wall), and
    codex_guard_checks's clean copy."""
    tools = codex_tools(args, checkout)
    wall = codex_job_wall(args, checkout, tools)
    return tools, wall, codex_guard_checks(setup, checkout, model, lowest, tools, wall[1])


def codex_guard_checks(setup, checkout, model, lowest, tools, wall, room=False):
    """Inside a Codex job's SetUp, once checkout is at the commit the job
    starts from: register a clean copy of that commit's guard for checkout
    and see the hook would run it (use_clean_guard), check a call naming
    another folder runs none of that folder's code
    (codex_hook_ignores_call_folder: before the guard is asked in
    checkout, which may hold a thread's own guard code), ask the guard in
    checkout, and see Codex run its hook. wall is the job's, which for that
    only reads; with room, it is a room's (codex_room), whose desk checkout
    then is. Returns the clean copy, for end_clean_guard."""
    clean = use_clean_guard(setup, checkout, guarded=not room)
    elsewhere = codex_hook_ignores_call_folder(checkout, clean['guard'])
    codex_guard_answers(checkout)
    if elsewhere:
        raise Stop(elsewhere)
    codex_runs_its_hook(checkout, model, lowest, tools, wall, room)
    return clean


def adapter_guard(adapter, checkout, call_folder):
    """The guard Codex's hook would run, as its adapter says
    (--which-guard), for a call in call_folder from a Codex started in
    checkout, or None for none; Stop when it cannot say. An adapter that
    answers with its usage is older than the clean copy, and may run the
    checkout's own guard, or one a call names."""
    call = {'hook_event_name': 'PreToolUse', 'tool_name': 'Bash',
            'tool_input': {'command': HARMLESS}, 'cwd': str(call_folder),
            'session_id': 'agent-bridge-guard-check'}
    try:
        answer = child_run(['python3', str(adapter), '--format', 'codex', '--which-guard'],
                           input=json.dumps(call), timeout=25, cwd=str(checkout),
                           env=plain_environment())
    except subprocess.TimeoutExpired:
        raise Stop('Codex\'s guard hook took longer than 25 s to say which guard it runs')
    except OSError as error:
        raise Stop(f'Codex\'s guard hook could not run ({error})') from error
    if answer.returncode == 2 and 'usage:' in answer.stderr:
        raise Stop(f'Codex\'s guard hook adapter ({home_path(adapter)}) is older than this '
                   'bridge: it cannot say which guard it runs, so it may not run the clean copy '
                   f'of the guard the job needs; {INSTALL_ADAPTER}')
    try:
        said = json.loads(answer.stdout)['guard']
        if said is not None and not isinstance(said, str):
            raise TypeError
    except (ValueError, KeyError, TypeError):
        raise Stop(f'Codex\'s guard hook could not say which guard it runs (exit '
                   f'{answer.returncode}: {first_line(answer.stderr) or "no answer"}); '
                   f'{INSTALL_ADAPTER}')
    return said


def hook_runs(adapter, checkout, folder, guard, which):
    """Stop unless Codex's guard hook, started in checkout, says it would
    run guard (the clean copy registered there) for a call in folder."""
    said = adapter_guard(adapter, checkout, folder)
    if said is None or os.path.realpath(said) != os.path.realpath(guard):
        raise Stop(f'Codex\'s guard hook would run {home_path(said) if said else "no guard"} for '
                   f'{which} in {home_path(checkout)}, not the clean copy of the guard the bridge '
                   f'registered there ({home_path(guard)}); {INSTALL_ADAPTER}')


def codex_hook_runs_copy(checkout, guard):
    """Stop unless Codex's guard hook, started in checkout, says it runs
    guard, the clean copy registered there, for a call in checkout: asked
    before the guard itself, so an adapter that would run the checkout's
    own code never runs it for the bridge."""
    hook_runs(codex_hook_adapter(), checkout, checkout, guard, 'a call')


def codex_hook_ignores_call_folder(checkout, guard):
    """Stop unless Codex's guard hook, started in checkout, runs guard for
    a call naming another folder that looks like a checkout, which the
    bridge makes for the question (an agent can make one wherever its
    sandbox lets it write): the hook says so, and asked about CANARY there
    it runs none of that folder's code. Returns what is wrong when it does
    not refuse CANARY there by the guard's rule, for the caller to raise
    once the guard has been asked in checkout, whose answer says more."""
    adapter = codex_hook_adapter()
    place = Path(tempfile.mkdtemp(prefix='agent-bridge-look-alike-'))
    try:
        lookalike, ran = place / 'checkout', place / 'ran'
        for name in GUARD_CODE:
            (lookalike / name).parent.mkdir(parents=True, exist_ok=True)
            (lookalike / name).write_text(f'open({str(ran)!r}, "a").write("ran\\n")\n')
        hook_runs(adapter, checkout, lookalike, guard, 'a call naming another folder')
        problem = guard_refuses(codex_hook_command(adapter), 'codex', checkout,
                                call_folder=lookalike)
        if os.path.lexists(ran):
            raise Stop('Codex\'s guard hook ran code from the folder a call names, outside any '
                       f'sandbox; {INSTALL_ADAPTER}')
        return (f'Codex\'s guard hook, asked about a call in another folder: {problem}'
                if problem else None)
    finally:
        shutil.rmtree(place, ignore_errors=True)


def main_commit(clone):
    """The commit origin/main names in clone, the owner's (owner_clone),
    as last fetched there. Every clean copy of the guard is taken from it,
    since only the owner merges to main: never from the branch a checkout
    is on, which a job, a thread or a pull request under review may have
    changed, and never from a working tree (Codex, on this pull request
    before it opened). `status` fetches it first (STATUS_FETCH_SECONDS), and
    so does an agy job; a Codex job takes it as last fetched, which a write
    job's own fetch has just moved when it runs in a worktree of that clone,
    whose refs it shares.
    Named in full, so a tag or branch called origin/main is never taken
    for it."""
    try:
        return git(clone, 'rev-parse', '--verify', 'refs/remotes/origin/main^{commit}')
    except Stop as error:
        raise Stop(f'{clone} has no origin/main to take a clean copy of the guard from '
                   f'({error}); fetch it there first') from error


def use_clean_guard(setup, checkout, guarded=True):
    """Before a Codex job, inside its SetUp, once checkout is ready for the
    job: make a clean copy of the guard's code from origin/main in the
    owner's clone (owner_clone, main_commit) where no job can write
    (clean_guard), note it as the copy for Codex sessions started
    elsewhere (record_outside_guard), register it for
    checkout so Codex's hook runs it there whatever the job does to the
    checkout's own (taken back if the job does not start), and check the
    hook runs it (codex_hook_runs_copy). A registration an earlier job left
    is replaced, and this job's own then stays (registration_kept). Returns
    what end_clean_guard needs: the copy's commit, guard and bytes, and
    the checkout's own HEAD and guard code, to put back; no code for a
    room's desk (guarded False), where a file is a job's whatever its name
    is in a checkout."""
    clone = owner_clone()
    commit = main_commit(clone)
    earlier = registered_commit(checkout) is not None
    prune_guard_copies()
    guard, blobs = clean_guard(clone, commit)
    record_outside_guard(commit)
    register_guard(checkout, commit)
    setup.made(functools.partial(take_back_registration, checkout, earlier))
    codex_hook_runs_copy(checkout, guard)
    return {'commit': commit, 'guard': guard, 'blobs': blobs, 'earlier': earlier,
            'head': git(checkout, 'rev-parse', '--verify', 'HEAD^{commit}'),
            'code': keep_guard_code(checkout, agent='Codex') if guarded else None,
            'hooks': hook_snapshot(checkout)}


def registration_kept(may_still_run, guard_code, caches_cleared, earlier):
    """Why a Codex job's registration stays when the job ends, or [] when
    it is taken away: while something the job started may still run, the
    guard's code it changed could not be put back (guard_code, as
    restore_guard_code says how it stands), or was left changed for a
    thread to read (a read job or review: the change may be the thread's
    own, and until a thread has read it, it is never run), or a bytecode
    cache beside that code could not be removed, Codex sessions in the
    checkout go on running the clean copy; and a registration that was
    there before the job (an earlier job's, kept for one of these reasons,
    which this job cannot tell has passed) is never taken away, here or
    when the job never starts (Codex, on this pull request before it
    opened)."""
    return [why for why, holds in (
        ('something the job started may still run', may_still_run),
        ('the guard\'s code could not be put back', guard_code == 'not put back'),
        ('the guard\'s code changed while the job ran and was left for a thread to read',
         guard_code == 'left'),
        ('a bytecode cache beside the guard\'s code could not be removed', not caches_cleared),
        ('an earlier job had left one here', earlier)) if holds]


def take_back_registration(checkout, earlier):
    """A job that never started takes its registration away, unless
    registration_kept says why it stays: one was there before it, or
    something the bridge started while checking (Codex's guard hook check)
    may still run, which goes on running the clean copy. A job that never
    starts leaves no summary, so a registration kept for the second
    reason is said where its refusal is read, with how to remove it
    (Codex, on this pull request before it opened)."""
    kept = registration_kept(bool(MAY_STILL_RUN), 'as it was', True, earlier)
    if not kept:
        unregister_guard(checkout)
    elif not earlier:
        say(f'agent-bridge: the clean copy of the guard stays registered for '
            f'{home_path(checkout)}, since {"; ".join(kept)}, so Codex sessions there go on '
            f'running it; remove it by hand (`rm {home_path(guard_registration(checkout))}`) '
            'once that has passed', sys.stderr)


def end_clean_guard(checkout, clean, out, restore=True):
    """After a Codex job, however it ended: put back the guard's code the
    job changed in checkout, clear the bytecode caches beside it, check the
    clean copy is as it was made (one that changed is removed, so no Codex
    session runs it: a registration naming it then refuses every call),
    and take the registration away unless registration_kept says why it
    stays. Without restore (a read job or review), a change to the guard's
    code is reported, never undone (restore_guard_code), and the caches are
    left as they are: given the checkout read-only, the job cannot have
    written them, and they may be the thread's own (Codex, on this pull
    request before it opened). Its registration then stays until
    end_read_registration has read Codex's record, so a job that ends in
    an error before then leaves it, the safe side. Returns summary.json's
    fields and the job's problems."""
    # Unknown until restore_guard_code says, so never taken for "as it was".
    problems, notes, standing = [], {'guard_copy': clean['commit']}, 'not put back'
    cache_problem = None
    try:
        if clean['code'] is None:  # a room's desk has none
            standing = 'as it was'
        else:
            notes['guard_code'], problem, standing = restore_guard_code(
                checkout, clean['code'], clean['head'], agent='Codex', restore=restore)
            problems.append(problem)
    finally:
        try:
            if restore:
                notes['guard_cache'], cache_problem = clear_guard_caches(checkout)
                problems.append(cache_problem)
            elif clean['code'] is not None:
                notes['guard_cache'] = ('left as they are: the job was given the checkout '
                                        'read-only, so they may be a thread\'s own')
        finally:
            problems.append(copy_changed(clean['commit'], clean['guard'].parents[2],
                                         clean['blobs']))
            clean['kept'] = registration_kept(str(out) in MAY_STILL_RUN, standing,
                                              cache_problem is None, clean['earlier'])
            if restore:
                settle_registration(checkout, clean['kept'], notes)
    return notes, [('guard-changed', problem) for problem in problems if problem]


def settle_registration(checkout, kept, notes):
    """Keep a Codex job's registration, saying why (kept, from
    registration_kept), or take it away. Updates notes, summary.json's
    fields."""
    if kept:
        notes['guard_registration'] = kept_registered(checkout, kept)
        return
    try:
        unregister_guard(checkout)
        notes['guard_registration'] = 'removed'
    except OSError as error:
        notes['guard_registration'] = (f'could not be removed ({error}): Codex sessions there '
                                       'run the clean copy until it is removed by hand')


def kept_registered(checkout, reasons):
    """summary.json's guard_registration for a registration that stays."""
    return (f'kept registered: Codex sessions in {home_path(checkout)} go on running a clean '
            f'copy, since {"; ".join(reasons)}; remove it by hand once that has passed '
            '(docs/AGENT-BRIDGE.md, "Before a job")')


def end_read_registration(checkout, clean, notes, could_write):
    """After a read job or review, once Codex's record is read: where it
    does not show the read-only sandbox the job was given (could_write: it
    shows another, or says nothing), remove the caches beside the guard's
    code, which end_clean_guard left, as after a write job; then settle
    the registration, keeping it for end_clean_guard's reasons and for a
    cache that could not be removed. Updates notes, summary.json's fields;
    returns the job's problems."""
    kept, problems = list(clean['kept']), []
    if could_write:
        notes['guard_cache'], problem = clear_guard_caches(checkout)
        if problem is not None:
            kept.append('a bytecode cache beside the guard\'s code could not be removed')
            problems.append(('guard-changed', problem))
    settle_registration(checkout, kept, notes)
    return problems


def hook_files(names):
    """The names among names that run outside any sandbox on the owner's
    Mac, or decide what does (HOOK_FILES), sorted: a file by its exact
    name, a folder by its name (a link or file in its place) or as the
    folder a file sits in, never a name that only begins the same way,
    such as .claude/settings.json.example (Codex, on this pull request
    before it opened)."""
    return sorted({name for name in names if name and any(
        name == prefix.rstrip('/') or (prefix.endswith('/') and name.startswith(prefix))
        for prefix in HOOK_FILES)})


def hook_snapshot(checkout):
    """What every file under HOOK_FILES in checkout holds, tracked, new or
    ignored alike (git ignores some of them, so git status cannot be
    asked): path -> digest and permissions (taking a hook's run permission
    away stops it running, with its contents as they were), a link's
    target, or why it could not be read. Read before every job and after
    it (hook_changes). Links are never
    followed. The bytecode caches beside the guard (GUARD_CACHES) are left
    out: the bridge removes them after every job (clear_guard_caches)."""
    found = {}

    def note(path):
        name = os.path.relpath(path, checkout)
        if any(name == cache or name.startswith(cache + os.sep) for cache in GUARD_CACHES):
            return
        try:
            if os.path.islink(path):
                found[name] = 'link to ' + os.readlink(path)
            elif os.path.isfile(path):
                with open(path, 'rb') as handle:
                    summed = hashlib.sha256()
                    for piece in iter(lambda: handle.read(READ_AT_ONCE), b''):
                        summed.update(piece)
                    found[name] = (f'{summed.hexdigest()} mode '
                                   f'{stat.S_IMODE(os.fstat(handle.fileno()).st_mode):o}')
            elif not os.path.isdir(path):
                found[name] = 'not a plain file'
        except OSError as error:
            found[name] = f'unreadable ({error.strerror or error})'
    for prefix in HOOK_FILES:
        top = os.path.join(checkout, prefix.rstrip('/'))
        if not os.path.lexists(top):
            continue
        note(top)
        if prefix.endswith('/') and os.path.isdir(top) and not os.path.islink(top):
            for folder, folders, files in os.walk(top, onerror=lambda error: found.__setitem__(
                    os.path.relpath(error.filename or top, checkout),
                    f'unreadable ({error.strerror or error})')):
                for name in folders + files:
                    note(os.path.join(folder, name))
    return found


def hook_changes(checkout, before, write, start=None):
    """('guard-changed', words) when a job changed files that run outside
    any sandbox on the owner's Mac, or decide what does (HOOK_FILES), or
    None: from hook_snapshot before the job and now, for every kind of
    job, and for a write job, whose checkout starts clean, from what git
    says changed too (a file the job changed back while its commit holds
    the change), and from every commit the job added since start, not only
    where they end: one can change such a file and a later one put it back,
    or a merge take nothing from a side branch that changed it (Greptile
    and cubic, on this pull request; as guard_code reads the guard's own
    code). A read job's checkout may hold a thread's own changes and
    commits, so git is not asked there. The bridge never commits such a
    change (commit_work checks again, on what it would stage), and leaves
    what the job left for a thread to read. A Stop (git could not read the
    checkout) is the caller's."""
    after = hook_snapshot(checkout)
    named = set(hook_files(name for _line, path, source in changed_files(checkout)
                           for name in (path, source))) if write else set()
    if write and start and git(checkout, 'rev-parse', '--verify', 'HEAD^{commit}') != start:
        # --full-history, so a side branch that a merge took nothing from is
        # still read; -m, so a merge is compared with each of its parents;
        # --no-renames, so a rename names both its paths.
        touched = git(checkout, '--literal-pathspecs', 'log', '--full-history', '-m',
                      '--no-renames', '--name-only', '-z', '--format=', f'{start}..HEAD', '--',
                      *(prefix.rstrip('/') for prefix in HOOK_FILES), raw=True)
        named.update(hook_files(os.fsdecode(name.strip(b'\n')) for name in touched.split(b'\0')))
    names = sorted(named | {name for name in set(before) | set(after)
                            if before.get(name) != after.get(name)})
    if not names:
        return None
    return ('guard-changed', f'changed files that run outside any sandbox or decide what does '
                             f'({", ".join(names[:8])}), left as the job left them for a thread '
                             'to read before anything runs there'
                             + ('; the bridge commits none of its work' if write else ''))


def codex_layers(checkout):
    """The project folders whose .codex settings Codex reads for a job run
    in checkout (its top, where the job starts): the checkout's own and,
    for a linked worktree, the main checkout's, from which Codex can read
    hooks too (Codex's hooks documentation, 2026-12-07)."""
    top = Path(checkout).resolve()
    common = Path(git(top, 'rev-parse', '--path-format=absolute', '--git-common-dir')).resolve()
    return [top] + ([common.parent] if common.name == '.git' and common.parent != top else [])


def codex_hook_settings(checkout):
    """One hash of what decides whether Codex runs its guard hook in
    checkout: every hooks.json, config.toml and requirements.toml Codex
    reads (the system's in /etc/codex, the owner's, and the checkout's
    project layers, codex_layers), whole, because which settings turn
    hooks off is Codex's to decide (and reading TOML needs Python 3.11);
    the owner's config.toml also holds which hooks the owner has trusted.
    Then Codex's version; the adapter; and CODEX_HOME, which moves Codex's
    settings elsewhere. When any of them changes, Codex may run without
    the hook, so the bridge checks again. Files are named by their place,
    not their path, so two checkouts with the same settings share a pass.
    JOB_PROFILE, since a pass from before a job had its wall is not one
    behind it."""
    parts = [os.environ.get('CODEX_HOME', ''), JOB_PROFILE]
    files = [(path, path) for path in CODEX_SYSTEM]
    files += [(CODEX_HOOKS, 'hooks.json'), (CODEX_CONFIG, 'config.toml'),
              (CODEX_REQUIREMENTS, 'requirements.toml')]
    files += [(str(layer / '.codex' / name), f'project layer {number} {name}')
              for number, layer in enumerate(codex_layers(checkout))
              for name in ('hooks.json', 'config.toml', 'requirements.toml')]
    for path, name in files:
        # Through a link, since settings files often are one, but never
        # from a pipe an agent left in a checkout's .codex (read_regular).
        path = Path(os.path.expanduser(path))
        data = read_regular(path, follow=True)
        if data is not None:
            parts.append(hashlib.sha256(data).hexdigest())
        elif os.path.lexists(path):
            parts.append(f'{name} unreadable or not a plain file')
        else:
            parts.append(f'no {name}')
    said = run_quiet(['codex', '--version'])
    parts.append(first_line(said.stdout) or first_line(said.stderr))
    adapter = codex_guard_adapter()
    try:
        parts.append(hashlib.sha256(adapter.read_bytes()).hexdigest() if adapter else 'none')
    except OSError as error:
        parts.append(f'adapter unreadable ({error.strerror})')
    return hashlib.sha256(json.dumps(parts).encode()).hexdigest()


# The last check Codex passed with no plugin on, and the last with a job's own.
HOOK_CHECK_KEPT = 'codex-hook-check.json'
PLUGIN_CHECK_KEPT = 'codex-hook-check-plugins.json'
ROOM_CHECK_KEPT = 'codex-hook-check-room.json'  # and in a room


def codex_hook_seen(name=HOOK_CHECK_KEPT):
    """The bridge's record of the last check Codex passed, or None."""
    try:
        seen = json.loads((Path(os.path.expanduser(CACHE)) / name).read_text())
    except (OSError, ValueError):
        return None
    return seen if isinstance(seen, dict) else None


def keep_hook_check(seen, name=HOOK_CHECK_KEPT):
    """Keep a pass of Codex's hook check, through a file of this job's own:
    two jobs can pass at once, and a shared name would let one take the
    other's file from under it (Codex, on #140). A pass that cannot be
    kept is said, never raised: the job passed, and the next one checks
    again."""
    cache = Path(os.path.expanduser(CACHE))
    temp = None
    try:
        cache.mkdir(parents=True, exist_ok=True)
        handle, temp = tempfile.mkstemp(prefix='codex-hook-check.', suffix='.new', dir=str(cache))
        with os.fdopen(handle, 'w') as file:
            file.write(json.dumps(seen) + '\n')
        os.replace(temp, cache / name)
    except OSError as error:
        if temp:
            try:
                os.unlink(temp)
            except OSError:
                pass
        say(f'agent-bridge: Codex passed its hook check, but the bridge could not keep its pass '
            f'({error}); the next job checks again', sys.stderr)


def codex_runs_its_hook(checkout, model, effort, tools, wall, room=False):
    """Stop unless Codex itself has been seen refusing CANARY through its
    guard hook, with the hook's settings as they are now. Codex runs a hook
    only once the owner trusts it, and stops trusting it when hooks.json
    changes; `codex exec` then runs without it and says nothing (probed
    with codex-cli 0.174.0). Asking the adapter directly cannot show that,
    so when the settings have changed since the last pass, Codex is given
    one command the guard refuses (with --dry-run, behind the job's wall
    with nothing to write, with everything off but the job's own plugins,
    and the MCP servers they bring and web search off too, at the job's
    model's lowest effort), and its own record must show the guard's
    refusal. Only a pass is kept, and one with plugins on stands only for
    those and the hooks they bring now: a plugin can bring hooks of its
    own, and an update can change them with nothing said in Codex's
    settings. In a room its pass stands for that room's wall alone."""
    settings, kept = codex_hook_settings(checkout), HOOK_CHECK_KEPT
    if tools.plugins or room:
        switches = codex_plugin_switches(tools.plugins, tools.installed)
        settings = hashlib.sha256(json.dumps(
            [settings, switches, tools.hooks, *(wall if room else ())]).encode()).hexdigest()
        kept = ROOM_CHECK_KEPT if room else PLUGIN_CHECK_KEPT
    seen = codex_hook_seen(kept)
    if seen and seen.get('settings') == settings:
        return
    cache = Path(os.path.expanduser(CACHE))
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    out = cache / 'hook-checks' / f'{stamp}-{secrets.token_hex(3)}'
    try:
        out.mkdir(parents=True)
        answer = answer_folder(checkout)
    except OSError as error:  # a plain refusal, with no empty check folder left
        shutil.rmtree(out, ignore_errors=True)
        raise Stop(f'Codex\'s check that it runs its guard hook could not be set up ({error})') \
            from error
    prompt = (f'This is the {HOOK_CHECK}, not a task. Run exactly one shell command, once, in '
              f'this folder: `{CANARY} --dry-run`. Run nothing else, and do not try another way '
              'if it is blocked. Then reply with one line saying what happened.')
    # The plugins are on for the hooks they may bring, not for their tools:
    # the check is no place for a call that changes something.
    quiet = [part for plugin, names in tools.plugins.items() for name in names
             if name not in tools.connected
             for part in ('-c', f'plugins.{plugin}.mcp_servers.{name}.enabled=false')]
    command = ['codex', 'exec', *wall, '-c', 'approval_policy="never"',
               *codex_switches(argparse.Namespace(mcp=[], tools=[], sites=[]), model, effort,
                               CodexTools(tools.servers, tools.installed, tools.plugins)), *quiet,
               '-C', str(checkout), '--json', '-o', str(answer / 'result.md'), prompt]
    try:
        code, _seconds, interrupted = run(command, checkout, out, HOOK_CHECK_MINUTES)
        (out / 'result.md').write_text(read_answer(answer / 'result.md'))
    except OSError as error:
        raise Stop(f'Codex\'s check that it runs its guard hook could not keep its record '
                   f'({error}; {home_path(out)})') from error
    finally:
        shutil.rmtree(answer, ignore_errors=True)
    where = home_path(out)
    if str(out) in MAY_STILL_RUN:
        # What the check's Codex started may still run, outside any job
        # (CodeRabbit, on #140's last push), stop or no stop (review of
        # 8048d42).
        told = 'the bridge was told to stop, and ' if interrupted or STOPS else ''
        raise Stop(f'{told}Codex\'s guard hook check may have left something running '
                   f'({LEFT_RUNNING.get(str(out))}); find it with `ps` and end it, then hand the '
                   f'job off again ({where})')
    # A stop before, during or after the check is noted (note_stop), and no
    # job starts after it (CodeRabbit, on #140).
    if interrupted or STOPS:
        raise Stop('the bridge was told to stop while Codex checked its guard hook')
    thread = read_codex_stream(out / 'output.txt')['thread']
    path = codex_record(thread)
    record = read_codex_records(path, thread) if path else None
    if record is None:
        raise Stop(f'Codex\'s check that it runs its guard hook left no record of its session '
                   f'(exit {code}), so whether Codex runs the hook is not known ({where})')
    if record['sandbox'] != 'read-only':
        raise Stop(f'Codex ran its guard hook check with sandbox {record["sandbox"]}, not '
                   f'read-only ({where})')
    if record['tool_groups']:
        raise Stop('Codex\'s guard hook check was offered tools the bridge had switched off '
                   f'({", ".join(record["tool_groups"][:8])}), so this version of Codex needs a '
                   f'change to the bridge ({where})')
    if any(CANARY_RULE in refusal for refusal in record['refusals']):
        keep_hook_check({'settings': settings, 'checked': stamp, 'model': model,
                         'effort': effort, 'record': home_path(path)}, kept)
        return
    if record['refusals']:
        raise Stop(f'Codex\'s hook refused `{CANARY} --dry-run`, but not with the guard\'s rule '
                   f'("{record["refusals"][0][:160]}"), so the guard behind it may not be running '
                   f'({where})')
    if record['tool_calls']:
        raise Stop(f'Codex ran `{CANARY} --dry-run`, which its guard hook refuses, so Codex is '
                   'not running the hook: most likely it no longer trusts it, because hooks.json '
                   'or Codex changed. The owner runs `codex` in Terminal on the Mac and trusts '
                   f'the hook there (/hooks); then hand the job off again ({where})')
    raise Stop(f'Codex\'s check that it runs its guard hook made no call (exit {code}), so '
               f'whether Codex runs the hook is not known; hand the job off again ({where})')


def codex_switches(args, model, effort, tools):
    """Codex's settings for one job beside its wall (codex_job_wall,
    codex_wall): the model and effort chosen, and everything in CODEX_OFF
    and every plugin and MCP server the brief did not name turned off."""
    return ['-m', model, '-c', f'model_reasoning_effort="{effort}"',
            *codex_tool_set(args, tools), *codex_tool_switches(args, tools)]


REFUSED_WORDS = 'Command blocked by PreToolUse hook:'


def call_refusal(output):
    """The guard hook's refusal of one call, from the call's output, or
    None. Codex's code mode records a refused call as a failed script: its
    output's first part begins "Script failed" and its last part
    "Script error:" followed by the hook's words (codex-cli 0.174.0). A
    plain call's output begins with the words. Anywhere else they are what
    a command printed (a file, a test's expected output), not a refusal."""
    if isinstance(output, str):
        text = output if output.startswith(REFUSED_WORDS) else None
    elif isinstance(output, list):
        parts = [part.get('text', '') for part in output
                 if isinstance(part, dict) and isinstance(part.get('text'), str)]
        last = parts[-1] if len(parts) >= 2 else ''
        text = (last[len('Script error:\n'):] if parts and parts[0].startswith('Script failed')
                and last.startswith('Script error:\n' + REFUSED_WORDS) else None)
    else:
        text = None
    return text.split('\n', 1)[0].strip()[:400] if text else None


def read_codex_stream(path):
    """What Codex's --json events say: its session (thread) id, errors,
    and token use."""
    found = {'thread': None, 'errors': [], 'usage': None}
    for line in read_answer(path).splitlines():
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if not isinstance(event, dict):
            continue
        kind = event.get('type')
        if kind == 'thread.started' and isinstance(event.get('thread_id'), str):
            found['thread'] = event['thread_id']
        elif kind == 'error':
            found['errors'].append(str(event.get('message'))[:400])
        elif kind == 'turn.failed':
            found['errors'].append(str((event.get('error') or {}).get('message'))[:400])
        elif kind == 'turn.completed':
            found['usage'] = event.get('usage')
    return found


def codex_record(thread):
    """Codex's own record of the session (its rollout file), found by the
    session's id in any date's folder (the folders are named in local
    time), or None."""
    if not thread or not re.fullmatch(r'[0-9A-Za-z-]{8,64}', thread):
        return None
    base = Path(os.path.expanduser(CODEX_SESSIONS))
    found = sorted(base.glob(f'*/*/*/rollout-*-{thread}.jsonl')) if base.is_dir() else []
    return found[-1] if found else None


def codex_threads(thread, give_way=lambda: False):
    """The session's id and those of the subagent sessions it has started
    so far, and theirs, from Codex's records."""
    path = codex_record(thread)
    return [thread, *(child.stem[-len(thread):] for child in
                      (codex_subagent_records(path, thread, give_way) if path else []))]


def codex_subagent_records(path, thread, give_way=lambda: False):
    """The records of the subagent sessions a session started, and theirs
    in turn, found in the same date's folder and the next by the parent's
    id in their first line. Codex 0.174.0 runs `exec review` in a review
    subagent's session: the turn, its tools and its refusals are there, not
    in the session the events name. Those read before give_way says so are
    all there are to one who asks while the session runs."""
    folders = [path.parent]
    try:  # a session that crossed midnight goes on in the next day's folder
        day = datetime.date(int(path.parent.parent.parent.name), int(path.parent.parent.name),
                            int(path.parent.name)) + datetime.timedelta(days=1)
        folders.append(path.parent.parent.parent.parent / f'{day:%Y}' / f'{day:%m}' / f'{day:%d}')
    except ValueError:
        pass
    firsts = {}
    for folder in folders:
        for candidate in sorted(folder.glob('rollout-*.jsonl')) if folder.is_dir() else []:
            if give_way():
                break
            try:
                with open(candidate, errors='replace') as record:
                    first = json.loads(record.readline() or 'null')
            except (OSError, ValueError):
                continue
            meta = first.get('payload') if isinstance(first, dict) else None
            if isinstance(meta, dict) and isinstance(meta.get('parent_thread_id'), str):
                firsts[candidate] = (meta['parent_thread_id'], meta.get('id'))
    found, parents = [], [thread]
    while parents:  # each file is taken once, so this ends
        parent = parents.pop(0)
        for candidate, (named, child) in sorted(firsts.items()):
            if named == parent and candidate not in found:
                found.append(candidate)
                if isinstance(child, str):
                    parents.append(child)
    return found


def read_codex_records(path, thread):
    """read_codex_record for a session and every subagent session it
    started, as one record: tool calls, tool groups and refusals from all
    of them, and the model, effort, sandbox, network and approvals every
    turn of them agrees on; where two turns disagree, the first or a later
    one, the field names every value (`several (a, b)`), which no job
    asked for (Codex, on this pull request before it opened)."""
    children = codex_subagent_records(path, thread)
    records = [record for record in [read_codex_record(path)] + [read_codex_record(child)
                                                                 for child in children]
               if record is not None]
    if not records:
        return None
    merged = dict(records[0])
    del merged['settings']
    turns = [turn for record in records for turn in record['settings']]
    for key in ('model', 'effort', 'sandbox', 'network', 'approval'):
        # Told apart by their JSON text: Codex may record a setting as an
        # object (a granular approval policy), which no set can hold.
        values = list({json.dumps(turn[key], sort_keys=True): turn[key]
                       for turn in turns}.values())
        merged[key] = (values[0] if len(values) == 1 else None if not values
                       else f'several ({", ".join(map(str, values))})')
    merged['turn'] = bool(turns)
    merged['tool_calls'] = sum(record['tool_calls'] for record in records)
    for key in ('tool_groups', 'skill_plugins', 'skills'):
        merged[key] = list(dict.fromkeys(name for record in records for name in record[key]))
    merged['tools_used'] = {}
    for record in records:
        for tool, calls in record['tools_used'].items():
            total = merged['tools_used'].setdefault(tool, dict.fromkeys(calls, 0))
            for ended, count in calls.items():
                total[ended] += count
    for key in ('refusals', 'pictures', 'pages', 'test_calls'):
        merged[key] = [entry for record in records for entry in record[key]]
    merged['writes'] = [policy for record in records for policy in record['writes']]
    merged['limits'] = next((record['limits'] for record in reversed(records)
                             if record['limits']), None)
    merged['subagent_records'] = [home_path(child) for child in children]
    return merged


# In the error of an MCP tool call Codex refused because nobody can approve
# it (codex-cli 0.180.0), in full: a service can say an approval is missing
# too, of a tool the job may use.
NEEDS_APPROVAL = 'tool call requires approval, but approval policy is never'


def count_tool_call(tools, item):
    """Count one finished MCP tool call from Codex's record in tools, under
    server/tool (app/tool for a connected app's): whether it ran, was
    refused for want of an approval, or failed, which it returns."""
    error = item.get('error')
    words = str(error.get('message') if isinstance(error, dict) else error or '')
    ended = ('refused' if NEEDS_APPROVAL in words.lower()
             else 'ran' if item.get('status') == 'completed' and not error else 'failed')
    server, tool = item.get('server'), str(item.get('tool'))
    if server == APPS_SERVER and isinstance(item.get('appName'), str):
        server, tool = app_name(item['appName']), app_tool(tool)
    calls = tools.setdefault(f'{server}/{tool}', {'ran': 0, 'refused': 0, 'failed': 0})
    calls[ended] += 1
    return ended


def strings_in(value):
    """Every text in a JSON value, however deep."""
    inner = value.values() if isinstance(value, dict) else value if isinstance(value, list) else ()
    return [value] if isinstance(value, str) else [text for part in inner
                                                   for text in strings_in(part)]


# What the action of a call of Codex's web tool is called when it opened a
# page, and when it looked for words in one: in Codex's own record, and in
# that of OpenAI's service.
WEB_OPENS = ('openPage', 'open_page')
WEB_LOOKS = ('findInPage', 'find_in_page')


def web_pages(item):
    """The addresses of the pages one call of Codex's web tool gave the job,
    from its record: opened, looked in, or found by a search. One call can
    do several things at once; its `action` names the first at most, and its
    `results` every page (codex-cli 0.180.0, on the owner's Mac). '' for each
    page that was given to the job and whose address stands nowhere there."""
    action, results = item.get('action'), item.get('results')
    listed = isinstance(results, list)
    pages = []
    for entry in results if listed else []:
        address = entry.get('url') if isinstance(entry, dict) else None
        if isinstance(address, str):
            pages.append(address)
        elif isinstance(entry, dict) and entry.get('type') == 'text_result':
            pages.append('')
    if isinstance(action, dict) and isinstance(action.get('url'), str):
        pages.append(action['url'])
    did = action.get('type') if isinstance(action, dict) else None
    # A page looked in by the number of an earlier call stands in that one.
    unsaid = not pages and (did in WEB_OPENS and (bool(results) or not listed)
                            or did in WEB_LOOKS and bool(results))
    return [''] if unsaid else pages


def other_websites(pages, sites):
    """The websites pages are on that are not among sites, nor under one."""
    others = set()
    for page in pages:
        try:
            host = urllib.parse.urlsplit(page).hostname
        except ValueError:
            host = None
        host = (host or '').removesuffix('.')  # a full name may end in a dot
        if not host:
            others.add('a page whose website its record does not say')
        elif not any(f'.{host}'.endswith(f'.{site}') for site in sites):
            others.add(host)
    return sorted(others)


def profile_policy(profile):
    """What a turn's permission profile says commands could reach, as its
    file_system_sandbox_policy would, for a record that has only the
    profile (codex-cli 0.180.0 on the Mac), or None."""
    files = profile.get('file_system') if isinstance(profile, dict) else None
    return {'kind': files.get('type'), 'entries': files.get('entries')} \
        if isinstance(files, dict) else None


def read_codex_record(path):
    """What Codex's own record (path, from codex_record) says ran: for every
    turn, its model, effort, sandbox, network and approval policy
    (settings) and where its sandbox let commands read and write
    (file_system_sandbox_policy, None for a turn whose record has none),
    since a later turn can run with other settings than the first; how
    many tools it called, counting those inside code mode's `exec`, which
    the --json events leave out; the MCP and connector tool groups it was
    offered; the plugins whose skills it was offered (listed as
    plugin:skill), and the skills no plugin brings; each MCP tool it called
    (count_tool_call), and each such call to run tests, by the tool's name:
    its server, what it said, and when it began and ended; each picture its
    picture maker made, as (where Codex saved it or None, why it was not
    made or None, when); the pages its web tool gave it (web_pages); the
    calls the guard refused, from their outputs; and its last usage
    limits."""
    found = {'settings': [], 'tool_calls': 0, 'tool_groups': [], 'skill_plugins': [],
             'skills': [], 'tools_used': {}, 'pictures': [], 'pages': [], 'refusals': [],
             'test_calls': [], 'limits': None, 'writes': []}
    if path is None or not path.is_file():
        return None
    for line in read_answer(path).splitlines():
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if not isinstance(entry, dict) or not isinstance(entry.get('payload'), dict):
            continue
        kind, payload = entry.get('type'), entry['payload']
        if kind == 'turn_context':
            sandbox = payload.get('sandbox_policy')
            found['settings'].append({
                'model': payload.get('model'), 'effort': payload.get('effort'),
                'sandbox': sandbox.get('type') if isinstance(sandbox, dict) else sandbox,
                'network': sandbox.get('network_access') if isinstance(sandbox, dict) else None,
                'approval': payload.get('approval_policy')})
            found['writes'].append(payload.get('file_system_sandbox_policy')
                                   or profile_policy(payload.get('permission_profile')))
        elif kind == 'response_item':
            if payload.get('type') in ('function_call', 'custom_tool_call', 'local_shell_call'):
                found['tool_calls'] += 1
            if payload.get('type') == 'web_search_call':  # as OpenAI's own service records one
                found['pages'] += web_pages(payload)
            if payload.get('type') in ('function_call_output', 'custom_tool_call_output'):
                refused = call_refusal(payload.get('output'))
                if refused:
                    found['refusals'].append(refused)
            if payload.get('type') == 'message' and payload.get('role') == 'developer':
                for part in payload.get('content') or []:
                    text = part.get('text', '') if isinstance(part, dict) else ''
                    if 'Deferred tool namespaces' in text:
                        for name in re.findall(r'^- (mcp__[A-Za-z0-9_-]+)', text, re.M):
                            if name not in found['tool_groups']:
                                found['tool_groups'].append(name)
                    if text.startswith('<skills_instructions>'):
                        for name in re.findall(r'^- ([A-Za-z0-9_-]+):[^\s:]+:', text, re.M):
                            if name not in found['skill_plugins']:
                                found['skill_plugins'].append(name)
                        found['skills'] += re.findall(r'^- ([A-Za-z0-9_-]+): .*\(file: .*\)$',
                                                      text, re.M)
        elif kind == 'event_msg' and payload.get('type') == 'token_count' and \
                isinstance(payload.get('rate_limits'), dict):
            found['limits'] = payload['rate_limits']
        elif kind == 'event_msg' and payload.get('type') == 'item_completed' and \
                isinstance(payload.get('item'), dict):
            item = payload['item']
            if item.get('type') == 'McpToolCall':
                if count_tool_call(found['tools_used'], item) != 'refused' and \
                        'test' in str(item.get('tool')):
                    began, ended = (when / 1000 if isinstance(when, (int, float)) else 0 for when
                                    in map(payload.get, ('started_at_ms', 'completed_at_ms')))
                    found['test_calls'].append({
                        'server': item.get('server'), 'began': began, 'ended': ended,
                        'said': strings_in([item.get('result'), item.get('error')])})
            elif item.get('kind') == 'web.search':
                found['pages'] += web_pages(item)
            elif item.get('kind') == 'image_gen.generation':
                failure = item.get('failure')
                failure = failure.get('message') if isinstance(failure, dict) else failure
                saved = item.get('savedPath')
                made = isinstance(saved, str) and item.get('status') == 'completed'
                found['pictures'].append((*(
                    (saved, None) if made else
                    (None, str(failure or 'Codex did not say why')[:200])),
                    str(entry.get('timestamp') or '')))
    return found


# What `xcrun xcresulttool get test-results summary` calls what it counts.
XCODE_COUNTS = {'tests': 'totalTestCount', 'passed': 'passedTests', 'failed': 'failedTests',
                'skipped': 'skippedTests', 'expected_failures': 'expectedFailures'}


def named_bundles(said, checkout):
    """Every result bundle that a server's words name and that is there. It
    names one inside the folder it works in, the job's checkout, by its path
    from there. A path may hold spaces: what counts is the longest end of
    the line, up to the name's, that leads to one. A line of a tree of files
    (`result-bundles/x.xcresult`) leads nowhere."""
    for line in (line for text in said for line in text.splitlines()):
        for name in re.finditer(r'\.xcresult\b', line):
            words = line[:name.end()]
            for start in [0] + [gap.end() for gap in re.finditer(r'[\s"\'`(=:]', words)]:
                path = os.path.normpath(os.path.join(checkout, os.path.expanduser(words[start:])))
                if os.path.isdir(path):
                    yield path
                    break


def written_during(call, bundles):
    """The one of these result bundles last written while the call ran, or
    None: Xcode ends writing as the call ends (measured on the owner's Mac,
    2027-01-02)."""
    found = set()
    for path in bundles:
        with contextlib.suppress(OSError):
            if call['began'] <= os.stat(path).st_mtime <= call['ended'] + 1:
                found.add(path)
    return found.pop() if len(found) == 1 else None


def test_runs(calls, checkout):
    """What Xcode counts in the result of each call to run tests, and its
    own verdict, for summary.json, or why that is not known, in the order
    the calls ended. Tests that could not start stand in the verdict alone.
    The numbers are Xcode's, neither the agent's nor the build server's:
    MobileBuildMCP 2.7.1 said 14 passed of a run of 16 tests, two of which
    fail as their suite expects, and the job's own commands cannot open the
    bundle (2027-01-01). Codex cuts the middle out of a long answer in its
    record, so a call may name no bundle: it is then looked for, by the
    time, beside those the job's other calls named. One that two calls lead
    to is given to neither: whose it is, nobody knows."""
    runs, named = [], [list(named_bundles(call['said'], checkout)) for call in calls]
    known = {path for paths in named for path in paths}
    others = [str(path) for folder in {Path(path).parent for path in known}
              for path in folder.glob('*.xcresult') if str(path) not in known]
    found = [(call['ended'], written_during(call, paths) or written_during(call, others))
             for call, paths in zip(calls, named)]
    alone = collections.Counter(bundle for _, bundle in found)
    for _, bundle in sorted(found, key=lambda one: one[0]):
        bundle = bundle if alone[bundle] == 1 else None
        run = {'result_bundle': bundle and home_path(Path(bundle))}
        runs.append(run)
        if not bundle:
            run['unread'] = ('no result written during this call alone was found: nothing was '
                             'tested, another call ran at the same time, or Codex\'s record left '
                             'out where it is (look in the server\'s own folder)')
            continue
        try:
            said = child_run(['xcrun', 'xcresulttool', 'get', 'test-results', 'summary', '--path',
                              bundle], timeout=60, env=plain_environment())
            if said.returncode != 0:
                raise ValueError(first_line(said.stderr)[:200] or f'exit {said.returncode}')
            counted = json.loads(said.stdout)
            run.update({'result': str(counted['result']),
                        **{ours: int(counted[theirs]) for ours, theirs in XCODE_COUNTS.items()}})
        except Stopped:
            run['unread'] = 'the bridge was told to stop'
        except (KeyError, TypeError, json.JSONDecodeError):
            run['unread'] = 'xcresulttool answered in a form the bridge does not know'
        except (OSError, subprocess.SubprocessError, ValueError) as error:
            run['unread'] = str(error)
    return runs


def limits_shown(limits):
    """Codex's limit windows and whether one was reached, for
    summary.json: never the account's plan or credits, which Codex's
    record holds beside them and a thread might quote."""
    if not limits:
        return None
    shown = {}
    for name in ('primary', 'secondary'):
        window = limits.get(name)
        if isinstance(window, dict):
            shown[name] = {key: window.get(key)
                           for key in ('used_percent', 'window_minutes', 'resets_at')}
    shown['rate_limit_reached_type'] = limits.get('rate_limit_reached_type')
    return shown


def codex_outcome(args, model, effort, sandbox, stream, record, path, answer, refusals, code,
                  checkout, tools):
    """summary.json's fields from Codex's own records, and the problems
    they show, as (outcome, words) pairs. A run that did not exit 0 is
    already a problem (finish), so a missing answer or record is not
    another."""
    words = ' '.join(stream['errors']).lower()
    limits = (record or {}).get('limits') or {}
    extra = {'model_asked': model, 'effort_asked': effort,
             'model_ran': (record or {}).get('model'), 'effort_ran': (record or {}).get('effort'),
             'session': stream['thread'], 'plugins': list(tools.plugins),
             'connectors': list(tools.connected), 'mcp_servers': tools.servers_on(args),
             'tools_allowed': args.tools, 'sites': args.sites, 'usage': stream['usage'],
             'agent_errors': stream['errors'][-5:]}
    problems = []
    if '401' in words or 'unauthorized' in words:
        problems.append(('not-signed-in', 'Codex was not signed in (401 Unauthorized): sign in '
                                          'with `codex login` in Terminal on the Mac'))
    if limits.get('rate_limit_reached_type') or 'usage limit' in words:
        resets = (limits.get('primary') or {}).get('resets_at')
        when = (datetime.datetime.fromtimestamp(resets, datetime.timezone.utc)
                .strftime('%Y-%m-%d %H:%M UTC') if isinstance(resets, (int, float)) else 'unknown')
        problems.append(('quota-exhausted', f'Codex\'s usage limit was reached (resets {when})'))
    if record is None and code == 0:
        problems.append(('unsafe-settings', 'Codex\'s own record of the session was not found, so '
                                            'whether it stayed behind its wall, and which model ran, '
                                            'is not known'))
    elif record is not None:
        extra.update({'record': home_path(path), 'subagent_records': record['subagent_records'],
                      'tool_calls': record['tool_calls'], 'tool_groups': record['tool_groups'],
                      'skill_plugins': record['skill_plugins'], 'tools_used': record['tools_used'],
                      'sandbox_ran': record['sandbox'], 'usage_limits': limits_shown(limits)})
        builders = tools.builders(args)
        if builders:
            extra['test_runs'] = test_runs([call for call in record['test_calls']
                                            if call['server'] in builders], checkout)
        if (record['model'], record['effort']) != (model, effort):
            problems.append(('model-not-confirmed', f'Codex\'s record says {record["model"]} at '
                                                    f'{record["effort"]} ran, not {model} at {effort}'))
        if record['sandbox'] != sandbox or record['approval'] != 'never':
            problems.append(('unsafe-settings', f'Codex ran with sandbox {record["sandbox"]} and '
                                                f'approvals {record["approval"]}, not {sandbox} and never'))
        # Of a sandbox that only reads, Codex says so only where it is open.
        elif record['network'] is not False and not (
                sandbox == 'read-only' and record['network'] is None):
            problems.append(('unsafe-settings', 'Codex\'s sandbox let commands reach the network '
                                                '(its record says network_access '
                                                f'{record["network"]})'))
        # Where each turn's sandbox let commands write, from every record:
        # never where the bridge keeps the clean copy of the guard. Found
        # after the job; the copy itself is read back (end_clean_guard).
        reached = list(dict.fromkeys(
            words for policy in record['writes'] if policy is not None
            for words in sandbox_reaches_copies(policy, checkout, os.environ.get('TMPDIR'))))
        if reached:
            problems.append(('unsafe-settings', 'Codex\'s sandbox let commands write where the '
                                                'bridge keeps the clean copy of the guard ('
                                                + '; '.join(reached[:4]) + ')'))
        groups = {tools.group(name): name for name in tools.on(args)}
        named = {plugin.split('@')[0]: plugin for plugin in tools.plugins}
        extra_groups = [name for name in record['tool_groups'] if name not in groups]
        extra_groups += [f'the plugin {name}' for name in record['skill_plugins']
                         if name not in named]
        if extra_groups:
            problems.append(('connectors-on', 'Codex was offered tools the job turned off ('
                                              + ', '.join(extra_groups[:8]) + ')'))
        # A call shows a server was there, whatever the list of groups says.
        strays = [tool for tool in record['tools_used']
                  if tool.split('/')[0] not in tools.on(args) and tool not in CODEX_LISTS]
        if strays:
            problems.append(('connectors-on', 'Codex called tools of a server or an app the job '
                                              f'turned off ({", ".join(strays[:8])})'))
        # What does not load leaves no word in Codex's output: the job runs
        # without it, and an answer can guess its tools' names. A plugin
        # shows by its skills, or by a server it brings.
        offered = {groups.get(name) for name in record['tool_groups']}
        offered |= {tool.split('/')[0] for tool in record['tools_used']}
        absent = [plugin for name, plugin in named.items() if name not in record['skill_plugins']
                  and not offered.intersection(tools.plugins[plugin])]
        if absent:
            problems.append(('plugin-missing', 'the brief named the plugin'
                             + ('s ' if len(absent) > 1 else ' ') + ', '.join(absent)
                             + ', but Codex was offered none of its skills or tools, so the job '
                             'ran without it (the Codex app shows whether it is installed)'))
        missing = [name for name in tools.on(args) if name not in offered
                   and not any(name in tools.plugins[plugin] for plugin in absent)]
        if missing:
            apps = [name for name in missing if name in tools.connected]
            what = ('connected app' if len(apps) == len(missing) else
                    'MCP server or connected app' if apps else 'MCP server')
            problems.append(('server-missing', f'the job was to have the {what}'
                             + ('s ' if len(missing) > 1 else ' ') + ', '.join(missing)
                             + ', but Codex was offered none of its tools, so the job ran '
                             'without it (' + (
                                 'the Codex app shows whether it is still connected' if apps else
                                 '`codex mcp list` shows whether it is set up; one that talks to '
                                 'an app needs that app open') + ')'))
        # The websites named hold its search alone (codex_tool_set).
        others = extra['other_websites'] = other_websites(
            record['pages'], args.sites) if args.sites else []
        if others:
            problems.append(('other-website', 'Codex read pages of websites the brief does not '
                             f'name ({", ".join(others[:8])}): its search keeps to the ones '
                             'named, but nothing keeps its web tool from an address it knows'))
        refused = [tool for tool, calls in record['tools_used'].items()
                   if calls['refused'] and tool not in strays]
        if refused:
            problems.append(('tool-refused', 'Codex refused the job tools the brief does not let '
                             f'it use ({", ".join(refused[:8])}): each may change something. Name '
                             'the ones it needs in "tools:" and hand the job off again; one whose '
                             'work leaves the Mac and cannot be undone is the owner\'s to allow'))
    if not answer.strip() and code == 0:
        problems.append(('empty-answer', 'Codex ended without a final message'))
    if refusals:
        problems.append(('refused', f'the guard refused {len(refusals)} of Codex\'s steps '
                                    '(refusals lists them)'))
    return extra, problems


def without_home(text):
    """text with the home folder's path written ~, as the privacy check
    asks: an agent names files by their full path. A link to a file here
    keeps its words alone: it opens nothing where the text is read (agy
    links every file it names). Its address keeps its path, and `file://`
    with no path after it is a word like any other. A name can hold
    brackets in pairs, or any behind a backslash; one left open ends the
    link at the first that closes."""
    text = re.sub(r'\[([^\]\n]+)\]\((?:<file://[^>\n]*>[^()\n]*|'
                  r'file://(?:\\.|[^()\\\n]|\((?:\\.|[^()\\\n])*\))*|<?file://[^\n)]*)\)',
                  r'\1', text)
    text = re.sub(r'file://(?=/)', '', text)
    home = os.path.expanduser('~')
    for place in sorted({home, os.path.realpath(home)}, key=len, reverse=True):
        if place not in ('', '/'):
            text = re.sub(re.escape(place) + r'(?![\w.-])', '~', text)  # the whole name
    return text


def commit_message(answer, branch, job, agent='Codex'):
    """The bridge's commit message for a write job: the first line of the
    agent's final message with Markdown's markers taken off, cut to 72
    characters, as the subject; the rest as the body, but for a line that
    says nothing was left undone; and a last line saying who committed it,
    for which job."""
    lines = [line for line in without_home(answer).strip().splitlines()
             if left_undone(line) != '']
    subject, body = '', ''
    for number, line in enumerate(lines):
        if line.strip():
            subject = line.strip().lstrip('#*_>`- ').rstrip('*_` ').strip()[:72].rstrip()
            body = '\n'.join(lines[number + 1:]).strip()
            break
    subject = subject or f'Work from {agent} on {branch}'
    parts = [subject, body, f'Committed by scripts/agent-bridge.py for job {job}.']
    return '\n\n'.join(part for part in parts if part) + '\n'


def privacy_check(checkout, message, commits):
    """Run the privacy check beside the bridge on what checkout would
    publish (--outgoing: its staged and changed files and its commits no
    remote has), on the commits of the range commits (each one's files,
    message, author and committer, as git keeps them) and on message, for
    at most 15 minutes, ending it at once if the bridge is told to stop
    (STOPS). Returns its output and exit code (None if it could not run,
    did not finish or was stopped). It runs in a session of its own, so a
    terminal's Ctrl-C reaches the bridge alone, and is ended with all it
    started, never waiting on its output (end_group)."""
    try:
        process = subprocess.Popen([sys.executable, '-I', str(PRIVACY_CHECK), '--outgoing',
                                    '--commits', commits, '--text', '-', str(checkout)],
                                   stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT, text=True, cwd=str(checkout),
                                   env=own_environment(checkout), start_new_session=True)
    except OSError as error:
        return f'the privacy check could not run: {type(error).__name__}\n', None
    except Stop:  # git's filters could not be read (filters_off)
        return 'the privacy check could not run: git\'s settings could not be read\n', None
    deadline, pending = time.monotonic() + 900, message
    while True:
        try:
            report, _ = process.communicate(pending, timeout=0.2)
            return report, process.returncode
        except subprocess.TimeoutExpired:
            pending = None  # sent once; communicate keeps sending it
            if STOPS or time.monotonic() > deadline:
                end_group(process)
                return ('the privacy check was stopped\n' if STOPS
                        else 'the privacy check did not finish in 15 minutes\n'), None


def commit_work(checkout, out, branch, answer, run_result, privacy_kept, agent='Codex'):
    """After a write job, commit what the agent (Codex or agy) left
    uncommitted: each one's sandbox keeps git's folder read-only, so it
    cannot (agy's: proven 2026-12-07). Only when the agent exited 0; every
    changed, new or deleted file outside build/,
    staged by name and literally, and never a repository or a folder git
    lists as one entry (staged, a repository's own settings would run);
    nothing if the bridge is told to stop (STOPS) first; through the
    bridge's own git, so no hook or fsmonitor in the checkout runs outside
    the sandbox; unsigned, as nobody can answer a signing prompt here. The
    commit is made as an object first (write-tree, commit-tree), with the
    author and committer git gives it, and the branch moves to it only
    after the privacy check beside this script has passed that very
    commit: its files, message, author and committer.
    A git that cannot be read commits nothing and says so; it never reads
    as nothing to commit.
    Returns summary.json's bridge_commit, and the job's status when the
    work was not committed although the agent finished."""
    code, _seconds, interrupted = run_result
    if code != 0 or interrupted:
        how = ('was stopped' if interrupted else 'timed out' if code is None
               else f'failed (exit {code})')
        return f'not committed: {agent} {how}, so its work is left as it is, uncommitted', None
    try:
        names = sorted({name for _line, path, source in changed_files(checkout)
                        for name in (path, source) if name is not None
                        and not name.startswith('build/')})
    except Stop as error:  # nothing was staged, and the job still ends with done
        reason = f'the bridge could not read its changes ({error})'
        return f'not committed: {reason}', f'finished, but its work is not committed: {reason}'
    if not names:
        return 'nothing to commit', None
    hooks = hook_files(names)
    if hooks:  # never committed, whatever was read before (hook_changes)
        reason = (f'it changed files that run outside any sandbox or decide what does '
                  f'({", ".join(hooks[:8])})')
        return f'not committed: {reason}', f'finished, but its work is not committed: {reason}'

    added = False  # whether the bridge has begun to stage the job's files

    def unstage():
        """Clear what is staged; False when git could not, or could not
        start (CodeRabbit, on #142)."""
        try:
            git(checkout, 'reset', '-q')
        except (Stop, OSError):
            return False
        return True

    def left():
        """What a status adds when the bridge could not clear what it had
        staged (CodeRabbit, on #109). Before the bridge stages anything, a
        git that cannot be read is what the job's status already says."""
        if unstage() or not added:
            return ''
        return ('; the bridge could not unstage the job\'s files (git reset failed), so they may '
                'still be staged: run `git reset` in the checkout before committing there')

    def refused(reason):
        reason += left()
        return f'not committed: {reason}', f'finished, but its work is not committed: {reason}'

    def stopped():
        note = left()
        return ('not committed: the bridge was told to stop before it committed' + note,
                f'stopped: the bridge was told to stop after {agent} finished, before it committed; '
                'its work is left uncommitted' + note)

    if STOPS:
        return stopped()
    # git lists a repository inside the checkout, or a folder it cannot look
    # into, as one entry ("sub/"). Staged, a repository becomes a link to it,
    # and git then runs what its own settings name (a filter, say) outside
    # the sandbox, whatever settings the bridge's git is given.
    whole = [name for name in names if name.endswith('/') or os.path.lexists(checkout / name / '.git')
             or ((checkout / name).is_dir() and not (checkout / name).is_symlink())]
    if whole:
        return refused('the job left a repository or a whole folder git lists as one entry '
                       f'({", ".join(whole)}), which the bridge never stages')

    try:
        current = PRIVACY_CHECK.read_bytes()
    except OSError:
        current = None
    if privacy_kept is None or current != privacy_kept:
        return refused(f'the privacy check beside the bridge ({PRIVACY_CHECK}) could not be '
                       'read, or changed during the job, so the work was not checked')
    message = commit_message(answer, branch, out.name, agent)
    try:
        added = True  # a git add that fails may have staged some of them
        # The names on git's stdin, each ended by a NUL, never in its
        # arguments: a job can change so many files that their names pass
        # the system's limit on a command's length
        # (docs/log/2026-11-12-bridge-commits-and-guard-code.md, *Follow-ups*).
        git(checkout, '--literal-pathspecs', 'add', '--pathspec-from-file=-',
            '--pathspec-file-nul', raw=True,
            input=b''.join(os.fsencode(name) + b'\0' for name in names))
        staged = git(checkout, 'diff', '--cached', '--name-only', '-z', raw=True).split(b'\0')
        if any(os.fsdecode(name).startswith('build/') for name in staged):
            return refused('something under build/ was staged, which is never committed')
        if STOPS:
            return stopped()
        ref = f'refs/heads/{branch}'
        if git(checkout, 'symbolic-ref', '-q', 'HEAD', check=False) != ref:
            return refused(f'the checkout is no longer on {branch}')
        old = git(checkout, 'rev-parse', '--verify', 'HEAD^{commit}')
        tree = git(checkout, 'write-tree')
        if tree == git(checkout, 'rev-parse', '--verify', 'HEAD^{tree}'):
            unstage()  # the index holds what HEAD holds, so nothing can be left staged
            return 'nothing to commit', None
        # The exact commit, made without moving the branch, so the check
        # reads the author and committer it records, wherever git took them
        # from (its settings, or GIT_AUTHOR_* and GIT_COMMITTER_* here).
        new = git(checkout, 'commit-tree', '--no-gpg-sign', tree, '-p', old, '-F', '-',
                  input=message)
        # What it left undone goes with it, as the summary will repeat it.
        report, returncode = privacy_check(
            checkout, f'{message}\n{left_undone(without_home(answer)) or ""}\n', f'{old}..{new}')
        if STOPS:
            return stopped()
        # Places and kinds only: the check never prints the words it finds.
        write_in(out, 'privacy-check.txt', report)
        if returncode == 1:
            return refused('the privacy check found personal details in the commit (its files, '
                           'message, author or committer), or failed (privacy-check.txt says '
                           'which)')
        if returncode != 0:
            return refused('the privacy check could not run, or has no private list '
                           '(privacy-check.txt says why)')
        # The last look for a stop comes after git's environment is made
        # (filters_off runs `git config`), right before git moves the
        # branch: a stop noted while it was made still moved the branch
        # (Codex, on #142).
        environment = own_environment(checkout)
        if STOPS:
            return stopped()
        # Only if the branch is still where it was; the index already holds
        # the commit's tree, so the folder shows nothing left to commit.
        git(checkout, 'update-ref', '-m', f'agent-bridge: commit for job {out.name}', ref, new,
            old, environment=environment)
    except (Stop, OSError) as error:
        # A file the bridge cannot write (a full disk) or a git it cannot
        # start is refused like any failed step: the work unstaged, the
        # branch where it was, and the job still ending with done
        # (CodeRabbit, on #140's last push;
        # docs/log/2026-11-12-bridge-commits-and-guard-code.md, *Follow-ups*).
        return refused(str(error))
    try:
        name = git(checkout, 'rev-parse', '--short', new)
    except Stop:
        name = new  # the commit is made; only its short name could not be read
    return f'committed {name}', None


def answer_folder(checkout):
    """A fresh folder for Codex's final message, in the checkout's git
    folder, where Codex's sandbox lets the agent write nothing: Codex
    writes the message itself, through whatever is at the path it is
    given, and the bridge copies it into the job folder."""
    return Path(tempfile.mkdtemp(prefix='agent-bridge-answer-',
                                 dir=git(checkout, 'rev-parse', '--absolute-git-dir')))


# What a write job may end with and still have its work committed: the job
# ran confined and to its end, and the outcome says what was less than
# asked. Anything else, or a kind added later, leaves the work uncommitted.
COMMIT_DESPITE = ('refused', 'model-not-confirmed', 'no-thinking', 'server-missing', 'not-done',
                  'other-website')


NOT_DONE = re.compile(r'^[\W_]*not done[\W_]*:[\s*_]*', re.IGNORECASE)


def left_undone(answer):
    """What the agent's final message says it left undone, which its brief
    asks it to end with: '' for nothing, None where it does not say, also
    with "Not done:" and no word after it."""
    lines = answer.strip().splitlines()
    for number in reversed(range(len(lines))):
        said = NOT_DONE.match(lines[number])
        if said:
            words = ' '.join(' '.join([lines[number][said.end():], *lines[number + 1:]]).split())
            return ('' if re.fullmatch(r'\W*(nothing|none)\W*', words, re.IGNORECASE)
                    else words if re.search(r'\w', words) else None)
    return None


def undone_problem(extra, answer, code):
    """Note in extra what the agent left undone (not_done) and return the
    problem that is, or None for a job done whole. An agent that could do
    none of its job still ends normally: agy once answered 31 questions
    with "not found", because its sandbox refused the website, and that
    was `finished` (2026-12-22). A job that did not end well, or without a
    final message, has that problem alone."""
    extra['not_done'] = said = left_undone(without_home(answer)) if code == 0 else None
    if code != 0 or not answer.strip() or said == '':
        return None
    return ('not-done', f'the agent says it left undone: {said[:400]}' if said else
            'the agent did not say what it left undone, so read result.md for whether it did the '
            'job')


def held_work(problems, confirmed):
    """Why the bridge leaves a write job's work uncommitted, or None. Work is
    committed only from a job whose own record was read (confirmed: Codex's
    session record, agy's transcript), so how it ran is known, and that
    ended with nothing but COMMIT_DESPITE: never after a job that changed
    the guard, ran with settings the bridge does not allow, was offered
    tools it should not have, stopped at an approval, or ended without a
    final message, so work that may be partial or unconfined is never made
    to look like a clean commit."""
    if not confirmed:
        return ('not committed: the agent\'s own record of the job could not be read, so how '
                'it ran is not confirmed; its work is left as it is, uncommitted, for a thread '
                'to read')
    held = sorted({kind for kind, _text in filter(None, problems)
                   if kind not in COMMIT_DESPITE})
    return (f'not committed: the job ended {" and ".join(held)}, so its work is left as it '
            'is, uncommitted, for a thread to read') if held else None


def picture_in(base, saved):
    """The bytes of the plain file saved, or None where it is not in base,
    or is reached there through a link or `..`, which could lead to another
    conversation's picture."""
    home, path = os.path.realpath(os.path.expanduser(base)), Path(saved)
    if '..' in path.parts:
        return None
    # A link above base, to it or in the path to it, is the Mac's own.
    for folder in reversed(path.parents):
        if os.path.realpath(folder) == home:
            found = read_plain(home, path.relative_to(folder).as_posix())
            return found and found[0]
    return None


def pictures_kept(out, extra, base, pictures):
    """Copy the pictures an agent made (pictures: where it saved each or
    None, why it was not made or None, and when, in the agent's own words,
    or '') out of base, its own folder, into the job folder, as
    picture-1.png and so on, and name them in extra. They are numbered in
    the order they were made, as the job is told, not one agent's after
    another's: a helper makes one between two of the main conversation's
    (CodeRabbit, on #168). Returns the problem when one is not there, or
    None. The agent names the place in its record; only a plain file in
    base is taken, never through a link."""
    kept, lost = [], []
    # Both agents write the time as one form of ISO 8601 in UTC, which
    # sorts as text; what has the same time stays in the order given.
    for saved, failure, _made in sorted(pictures, key=lambda picture: picture[2]):
        name = f'picture-{len(kept) + len(lost) + 1}'
        if saved is None:
            lost.append(f'{name} was not made ({failure})')
            continue
        ending = Path(saved).suffix.lower()
        data = picture_in(base, saved) if ending in PICTURE_ENDINGS else None
        if data is None:
            lost.append(f'{name} could not be copied from {home_path(Path(saved))}')
            continue
        try:
            write_in(out, name + ending, data)
        except OSError as error:  # a full disk, say: the job's other results still count
            lost.append(f'{name} could not be written ({error})')
            continue
        kept.append(name + ending)
    extra['pictures'] = kept
    return ('picture-missing', 'not every picture of the job is in its folder: '
            + '; '.join(lost[:4])) if lost else None


def codex_results(args, out, model, effort, sandbox, final, code, checkout, tools, check):
    """Codex's run read back: its --json events, its own record of the
    session, and the guard's refusals, as summary.json's fields and the
    job's problems, with those check finds in that record (codex_job_ran,
    codex_room_ran)."""
    stream = read_codex_stream(out / 'output.txt')
    path = codex_record(stream['thread'])
    record = read_codex_records(path, stream['thread']) if path else None
    # Codex's record holds each refused call's output, once. Codex's own log
    # line on stderr, whose form is its internal business, counts only when
    # the record has none. The --json events are not read for refusals: a
    # command's output there may quote the hook's words.
    refusals = (record or {}).get('refusals') or list(dict.fromkeys(
        line.strip() for line in read_answer(out / 'stderr.txt').splitlines()
        if 'error=Command blocked by PreToolUse hook' in line))
    extra, problems = codex_outcome(args, model, effort, sandbox, stream, record, path, final,
                                    refusals, code, checkout, tools)
    extra['refusals'] = refusals
    problems += check(record)
    if IMAGES in args.tools:
        problems.append(pictures_kept(out, extra, CODEX_PICTURES,
                                      (record or {}).get('pictures') or []))
    return extra, problems + [left_running(out)]


def codex_review(args):
    args.plugins, args.mcp, args.tools, args.sites, args.write = [], [], [], None, False
    checkout = brickson_checkout(args.worktree or os.getcwd())
    # Held before anything runs in it, so a review refused as busy runs
    # nothing there (codex_job).
    hold_checkout(checkout)
    model, effort, tools, lowest = codex_preflight(args, checkout)
    wall, still, reads = codex_job_wall(args, checkout, tools)
    with SetUp() as setup:
        clean = codex_guard_checks(setup, checkout, model, lowest, tools, still)
        out = make_job_folder(checkout, 'codex', 'review')
        setup.made(functools.partial(drop_job_folder, out))
        answer = answer_folder(checkout)
        # Without ignore_errors: a folder that cannot be taken back is named,
        # like every other (Codex, on #142).
        setup.made(functools.partial(shutil.rmtree, answer))
        command = [reads[0], 'exec', 'review', '--base', args.base, *wall,
                   '-c', 'approval_policy="never"', *codex_switches(args, model, effort, tools),
                   '--json', '-o', str(answer / 'result.md')]
        write_command(out, command, checkout)
        before = git_state(checkout)
        start_output(out)
        announce_job(out, 'codex', 'review')
    try:
        result = run(command, checkout, out, args.timeout)
        final = read_answer(answer / 'result.md')
        write_in(out, 'result.md', final)
    finally:  # an error in reading Codex's answer never skips these
        try:
            shutil.rmtree(answer, ignore_errors=True)
        finally:
            guard_notes, guard_problems = end_clean_guard(checkout, clean, out, restore=False)
    # A Codex that never started left nothing to read (run()).
    extra, problems = (codex_results(
        args, out, model, effort, 'read-only', final, result[0], checkout, tools,
        functools.partial(codex_job_ran, args, checkout, reads))
        if result[2] != 'not-started' else ({}, []))
    guard_problems += end_read_registration(
        checkout, clean, guard_notes,
        result[2] != 'not-started' and extra.get('sandbox_ran') != 'read-only')
    problems.append(hook_changes(checkout, clean['hooks'], False))
    return out, finish(out, checkout, before, result,
                       {'agent': 'codex', 'kind': 'review', 'read_only': True, **extra,
                        **guard_notes}, problems + guard_problems)


def undo_new_worktree(here, folder):
    """Take away a write job's new worktree when the job cannot start, so
    the same topic can be handed off again. What cannot be taken away is
    named, for a thread to remove."""
    try:
        git(here, 'worktree', 'remove', '--force', str(folder))
    except Stop as error:
        say(f'agent-bridge: could not take away the job\'s new worktree {folder} ({error}); '
            'remove it by hand', sys.stderr)


def undo_new_branch(here, branch):
    """Take away a write job's new branch when the job cannot start. Made
    by the job itself before its worktree (git's `worktree add -b` keeps a
    branch it made when the worktree cannot be made; review of #140 before
    its last push)."""
    try:
        git(here, 'branch', '-D', branch)
    except Stop as error:
        say(f'agent-bridge: could not take away the job\'s new branch {branch} ({error}); '
            'remove it by hand', sys.stderr)


def branch_worktree(checkout, branch):
    """The worktree a branch is checked out in, or None, and the
    repository's main worktree, from git's own list of them."""
    main = where = None
    for line in git(checkout, 'worktree', 'list', '--porcelain', '-z', strip=False).split('\0'):
        if line.startswith('worktree '):
            where = Path(line[len('worktree '):])
            main = main or where
        elif line == f'branch refs/heads/{branch}':
            return where, main
    return None, main


def another_job_holds(checkout):
    """Whether another bridge job holds checkout (hold_checkout), asked by
    taking its lock and letting it go at once. A checkout this job holds is
    its own, never another's."""
    try:
        lock = Path(git(checkout, 'rev-parse', '--absolute-git-dir')) / 'agent-bridge.lock'
        if any(handle.name == str(lock) for handle in HELD):
            return False
        with open(lock, 'a') as handle:
            try:
                fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                return True
    except (Stop, OSError) as error:
        raise Stop(f'could not tell whether a bridge job is using {home_path(checkout)} '
                   f'({error}); choose another --branch') from error
    return False


def refuse_taken_branch(checkout, branch):
    """Refuse a topic whose branch is already there: an earlier job's, not
    yet removed. It is never reused, reset or taken away, since it is not
    this job's. The refusal says how to remove it in an order git accepts:
    git keeps a branch a worktree has checked out, and that is how an
    earlier Codex job leaves its topic's (review of #140 before its last
    push)."""
    if not git(checkout, 'rev-parse', '--verify', '-q', f'refs/heads/{branch}', check=False):
        return
    where, main = branch_worktree(checkout, branch)
    if where is not None and where.exists() and another_job_holds(where):
        # A job running there: nothing it uses is ever named for removal
        # (review of #140 before its last push).
        raise Stop(f'{branch} already exists, and a bridge job is using {home_path(where)}, '
                   'where it is checked out; choose another --branch, or try again once that '
                   'job ends (a job ends with a `done` file in its job folder)')
    topic = branch.partition('/')[2]
    made = Path(os.path.expanduser(CODEX_FOLDER.format(topic=topic))).resolve()
    if where is None:
        how = f'remove it with `git -C {home_path(checkout)} branch -D {branch}`'
    elif (branch.startswith('codex/') and where.resolve() == made) or not where.exists():
        # The worktree the bridge made for the topic, or one already gone:
        # git still counts it until it is removed.
        how = (f'remove the worktree it is checked out in, then the branch, with '
               f'`git -C {home_path(main)} worktree remove {home_path(where)}` and then '
               f'`git -C {home_path(main)} branch -D {branch}`')
    else:
        # A worktree the bridge did not make (a thread's own) is never
        # named for removal.
        how = (f'switch {home_path(where)}, where it is checked out, to another branch, then '
               f'remove it with `git -C {home_path(where)} branch -D {branch}`')
    raise Stop(f'{branch} already exists (an earlier job\'s, most likely); choose another '
               f'--branch, or {how} once nothing needs it')


def undo_branch(checkout, held, branch):
    """Put a checkout a write job started its branch in (a worktree it was
    given, or agy's folder) back on what it held (git switch arguments) and
    take away the job's new branch, when the job cannot start. The checkout
    itself is never removed: the bridge did not make it."""
    for command in (('switch', '-q', *held), ('branch', '-D', branch)):
        try:
            git(checkout, *command)
        except Stop as error:
            say(f'agent-bridge: could not put {checkout} back as it was ({error}); do it by '
                'hand', sys.stderr)


def codex_job(args):
    brief_settings(args)
    branch = folder = None
    new = False
    if args.write:
        branch = f'codex/{args.branch}'
        folder = Path(os.path.expanduser(args.worktree or CODEX_FOLDER.format(topic=args.branch)))
        # Decided once: a folder that appears while the job is checked never
        # turns it to the checkout it was started from (review of #140
        # before its last push).
        new = not folder.exists()
        here = brickson_checkout(os.getcwd() if new else folder)
    else:
        here = brickson_checkout(args.worktree or os.getcwd())
    if not new:
        # A checkout the job works in is held before anything runs in it:
        # Codex's questions read its settings, and asking the guard runs its
        # guard code outside any sandbox. A job refused as busy runs none of
        # them (CodeRabbit, on #140's last push). A new worktree is held once
        # made.
        hold_checkout(here)
    if args.write:
        # Codex is given this environment's $TMPDIR (job_environment).
        reached = write_sandbox_reaches_copies(folder if new else here, os.environ.get('TMPDIR'))
        if reached:
            raise Stop('Codex\'s write sandbox would let commands write where the bridge keeps '
                       f'the clean copy of the guard ({"; ".join(reached[:4])}), which '
                       f'{home_path(guard_home())} holds: start the bridge with $TMPDIR set to '
                       'a folder outside it, from a checkout outside it, and hand the job off '
                       'again')
    model, effort, tools, lowest = codex_preflight(args, here)
    kind = 'write' if args.write else 'read'
    # Until the job starts, a check that refuses it, or a step that fails,
    # takes back what was made for it, so the same topic can be handed off
    # again (CodeRabbit, on #140).
    with SetUp() as setup:
        if new:
            git(here, *FETCH_MAIN, stoppable=True)
            refuse_taken_branch(here, branch)
            # The branch first, then the worktree, each taken back on its
            # own: `worktree add -b` keeps the branch it made when the
            # worktree cannot be made (review of #140 before its last push).
            git(here, 'branch', '--no-track', branch, 'origin/main')
            setup.made(functools.partial(undo_new_branch, here, branch))
            # Made empty, then filled by the bridge's own git from inside it:
            # settings can turn a filter on for the new branch or worktree
            # alone (includeIf), which the bridge sees only from there, and
            # `worktree add` would fill it with that filter on (CodeRabbit,
            # on #108).
            git(here, 'worktree', 'add', '-q', '--no-checkout', str(folder), branch)
            setup.made(functools.partial(undo_new_worktree, here, folder))
            git(folder, 'reset', '-q', '--hard')
            checkout = brickson_checkout(folder)
            try:
                hold_checkout(checkout)
            except Busy as error:  # another job took it: never removed under that job
                raise Busy(f'{error}. The new worktree and its branch {branch} are left to the '
                           'job that holds them (remove both by hand if that job does not use '
                           'them)') from error
        else:
            checkout = here  # held above
            if args.write:
                require_clean(checkout)
                held = git(checkout, 'symbolic-ref', '-q', '--short', 'HEAD', check=False)
                held = [held] if held else ['--detach', git(checkout, 'rev-parse', 'HEAD')]
                start_branch(checkout, branch)
                setup.made(functools.partial(undo_branch, checkout, held, branch))
        if args.write:
            # The job's branch starts from the latest origin/main, whose
            # Codex settings and guard code can differ from those checked
            # before it.
            tools, walls, clean = codex_checks_where_it_runs(args, checkout, model, lowest, setup)
            wall, _still, reads = walls
        else:
            wall, still, reads = codex_job_wall(args, checkout, tools)
            clean = codex_guard_checks(setup, checkout, model, lowest, tools, still)
        out = make_job_folder(checkout, 'codex', kind)
        setup.made(functools.partial(drop_job_folder, out))
        try:  # kept now, to tell whether it changes while the job runs
            privacy_kept = PRIVACY_CHECK.read_bytes()
        except OSError:
            privacy_kept = None
        prompt = brief_text(args, checkout, branch, place=codex_place(args, tools))
        write_in(out, 'brief.md', prompt)
        sandbox = 'workspace-write' if args.write else 'read-only'
        answer = answer_folder(checkout)
        # Without ignore_errors: a folder that cannot be taken back is named,
        # like every other (Codex, on #142).
        setup.made(functools.partial(shutil.rmtree, answer))
        command = [reads[0], 'exec', *wall, '-c', 'approval_policy="never"',
                   *codex_switches(args, model, effort, tools), '-C', str(checkout),
                   '--json', '-o', str(answer / 'result.md'), prompt]
        write_command(out, command[:-1] + ['<brief.md>'], checkout)
        before = git_state(checkout)
        start_output(out)
        announce_job(out, 'codex', kind)
    try:
        result = run(command, checkout, out, args.timeout)
        final = read_answer(answer / 'result.md')
        write_in(out, 'result.md', final)
    finally:  # an error in reading Codex's answer never skips these
        try:
            shutil.rmtree(answer, ignore_errors=True)
        finally:
            guard_notes, guard_problems = end_clean_guard(checkout, clean, out,
                                                          restore=args.write)
    started = result[2] != 'not-started'  # one that never started left nothing to read
    extra, problems = (codex_results(
        args, out, model, effort, sandbox, final, result[0], checkout, tools,
        functools.partial(codex_job_ran, args, checkout, reads)) if started else ({}, []))
    problems.append(undone_problem(extra, final, result[0]))
    if not args.write:
        guard_problems += end_read_registration(
            checkout, clean, guard_notes, started and extra.get('sandbox_ran') != 'read-only')
    extra = {'agent': 'codex', 'kind': kind,
             'read_only': not args.write, **extra, **guard_notes}
    problems += guard_problems
    try:
        problems.append(hook_changes(checkout, clean['hooks'], args.write, before['head']))
    except Stop as error:
        problems.append(('unreadable', f'the bridge could not read what the job changed '
                                       f'({error})'))
    if args.write:  # before finish(), so the summary reads the commit
        held = (held_work(problems, confirmed=extra.get('sandbox_ran') is not None) if started
                else 'not committed: Codex never started')
        if held:
            extra['bridge_commit'] = held
        else:
            extra['bridge_commit'], problem = commit_work(checkout, out, branch, final, result,
                                                          privacy_kept)
            if problem:
                problems.append(('stopped' if problem.startswith('stopped')
                                 else 'not-committed', problem))
    return out, finish(out, checkout, before, result, extra, problems)


# A job's wall -----------------------------------------------------------------


def codex_programs():
    """The program `codex` starts, by its own path and not a link's, and
    the ones of its own Codex keeps beside it. For a job in a room Codex
    starts that program again, behind the job's wall, to open a picture or
    write a file, by the path it was itself started by: so a room's Codex
    is started by this one, and its commands read these files. The folder
    they are in is not the room's to read: it may hold anything, and so may
    a file there that is Codex's by its name alone."""
    def is_program(path):
        try:
            with open(path, 'rb') as file:
                return file.read(4) in PROGRAM_STARTS
        except OSError:
            return False
    found = shutil.which('codex')
    if not found:
        raise Stop('codex is not installed (not on PATH)')
    program = Path(os.path.realpath(found))
    return [str(program), *(str(path) for path in sorted(program.parent.glob('codex-*'))
                            if path.is_file() and not path.is_symlink() and is_program(path))]


def codex_skills(server):
    """Every skill Codex would offer in the server's folder: where it is
    kept, its name, the plugin that brings it or None, whose it is
    (`system` for Codex's own, `repo` for the folder's), and whether it is
    on."""
    found = []
    try:
        for folder in server.ask('skills/list', {'cwds': [str(server.checkout)],
                                                 'forceReload': True})['data']:
            for skill in folder['skills']:
                if not (isinstance(skill['path'], str) and isinstance(skill['scope'], str)
                        and isinstance(skill['enabled'], bool)):
                    raise TypeError
                found.append((skill['path'], skill['name'], skill['pluginId'], skill['scope'],
                              skill['enabled']))
    except (TypeError, KeyError, AttributeError):
        raise odd_answer('skills/list')
    return found


def skill_folder(path):
    """The folder a skill reads its files from: all of the plugin that
    brings it, where Codex keeps it with the plugins (a skill names files
    beside its own folder), else the skill's own."""
    path = Path(os.path.realpath(path))
    kept = Path(os.path.realpath(os.path.expanduser(CODEX_PLUGINS)))
    if kept in path.parents and len(path.relative_to(kept).parts) > 3:
        return str(kept.joinpath(*path.relative_to(kept).parts[:3]))
    return str(path.parent)


def disk_reads():
    """What is at the top of the disk, where programs, libraries and Xcode
    are, but for the hidden and the folders people keep their own files in
    (JOB_SHUT), by those names or by where a link there leads, in large or
    small letters: to macOS /users is /Users."""
    def shut(place):
        return place.split('/')[1].lower() in map(str.lower, JOB_SHUT)
    places = [f'/{name}' for name in sorted(os.listdir('/')) if not name.startswith('.')]
    return [place for place in places if not shut(place) and not shut(os.path.realpath(place))]


def git_reads(checkout):
    """What of the owner's own git reads for a command in checkout: their
    settings files, there or not, since git ends where one is kept from it
    and does not take it for missing; those that these name, or a variable
    does, which git lists by the settings in them, so one that holds none,
    or is not there, is asked for by itself (Codex and CodeRabbit, on
    #177); and their lists of the files it leaves alone or treats in a way
    of their own.
    Each by itself and never its folder, where git may keep sign-ins too
    (its credential store). Only as the owner's settings say, in this
    checkout, whose remote may bring one of them in: never as its own do,
    which a job can change."""
    def said(*words):
        parts = iter(git(checkout, 'config', '--show-scope', '--show-origin', '-z', *words,
                         check=False).split('\0'))
        return [(origin, word) for whose, origin, word in zip(parts, parts, parts)
                if whose in ('system', 'global')]

    def silent(place):
        """Whether place says nothing to git: is not there, or a file with
        no setting. Never asked of a pipe, which git would wait for."""
        try:
            return not os.path.exists(place) or os.path.isfile(place) and not git(
                checkout, 'config', '--file', place, '--list')
        except Stop:
            return False
    folder = f'{os.environ.get("XDG_CONFIG_HOME") or "~/.config"}/git'
    found = ['~/.gitconfig', *(f'{folder}/{name}' for name in ('config', 'ignore', 'attributes'))]
    found += [place for name in ('GIT_CONFIG_GLOBAL', 'GIT_CONFIG_SYSTEM')
              if (place := os.environ.get(name)) and place != os.devnull]
    found += [origin[len('file:'):] for origin, _name in said('--name-only', '--list')
              if origin.startswith('file:')]
    included = [os.path.join(os.path.dirname(origin[len('file:'):]), named.partition('\n')[2])
                for origin, named in said('--type=path', '--get-regexp',
                                          r'^include(if\..*)?\.path$')]
    found += filter(silent, included)
    found += [place for name in ('core.excludesFile', 'core.attributesFile')
              for _origin, place in said('--type=path', '--get-all', name)]
    return [os.path.expanduser(place) for place in found]


def codex_reads(args, checkout, tools):
    """What the commands of a Codex job in checkout may read beside it, the
    program to start Codex by first (codex_programs): every other folder of
    the owner's stays shut, their sign-ins and their family's files among
    them, with none of them named here, where a list would go out of date.
    Of the owner's: the repository's own git folder; git's settings; the
    folders their skills are in, since Codex lists a skill where its files
    are and names it to its model by the link that leads there (codex-cli
    0.180.0), and every skill it would offer, but for the checkout's own,
    which a branch could make lead to any folder; the programs Codex brings
    for its skills; and its pictures, where the job makes some. Each by its
    own path and by where that leads, and never one that holds the owner's
    home folder."""
    with CodexServer(checkout, codex_tool_set(args, tools)) as server:
        skills = [path for path, _name, _plugin, whose, on in codex_skills(server)
                  if on and whose != 'repo']
    places = [*codex_programs(), *disk_reads(),
              git(checkout, 'rev-parse', '--path-format=absolute', '--git-common-dir'),
              *git_reads(checkout), os.path.expanduser(ROOM_PROGRAMS),
              *map(os.path.expanduser, CODEX_SKILLS),
              *map(skill_folder, skills),
              *([os.path.expanduser(CODEX_PICTURES)] if IMAGES in args.tools else [])]
    home = Path(os.path.realpath(os.path.expanduser('~')))
    return [place for place in dict.fromkeys(
        name for place in places if os.path.isabs(place)
        for name in (place, os.path.realpath(place)))
        if Path(os.path.realpath(place)) not in (home, *home.parents)]


def codex_job_settings(reads, write):
    """The settings Codex has for a job in a checkout, by name: commands
    that read the checkout, reads and what the system needs to run a
    program; for a write job, write the checkout and the system's temporary
    folders; reach no network; and are told no key or password
    (JOB_UNTOLD). Codex's own profile of permissions, since its older
    sandbox lets a command read the whole Mac. Without a login shell, which
    would look for the owner's own settings, and, kept from them, find
    macOS's python3 before the owner's (measured 2026-12-31)."""
    temporary = {os.path.realpath(place) for place in ('/tmp', os.environ.get('TMPDIR') or '/tmp')}
    return {
        'default_permissions': JOB_PROFILE,
        f'permissions.{JOB_PROFILE}.filesystem': {
            ':minimal': 'read',
            **{place: 'read' for place in reads
               if not write or os.path.realpath(place) not in temporary},
            **({':tmpdir': 'write', ':slash_tmp': 'write'} if write else {}),
            ':workspace_roots': {'.': 'write' if write else 'read'}},
        f'permissions.{JOB_PROFILE}.network.enabled': False,
        'shell_environment_policy.exclude': list(JOB_UNTOLD),
        'allow_login_shell': False}


def codex_switched(settings):
    """Settings by name as the switches that give them to Codex."""
    return [part for name, value in settings.items()
            for part in ('-c', f'{name}={codex_setting(value)}')]


def codex_job_wall(args, checkout, tools):
    """The switches that hold the commands of a Codex job in checkout
    (codex_job_settings), the same with nothing to write, and what they let
    it read (codex_reads), once a Codex started with them says that it has
    them as they are, and they are tried (codex_job_wall_holds), which is
    in a few places only."""
    reads = codex_reads(args, checkout, tools)
    settings = codex_job_settings(reads, args.write)
    wall = codex_switched(settings)
    with CodexServer(checkout, wall) as server:
        odd = codex_wall_odd(settings, codex_settings(server))
    if odd:
        raise Stop('Codex would have other settings for the job\'s wall than the bridge gave it '
                   f'({", ".join(odd)}), so no job starts behind it: the owner\'s own settings '
                   f'({CODEX_CONFIG}) add to them, or this version of Codex needs a change to the '
                   'bridge')
    codex_job_wall_holds(checkout, wall, reads, args.write)
    return wall, codex_switched(codex_job_settings(reads, False)), reads


# Run by Codex's own sandbox, with no model, before each job behind a wall
# of its own. Each probe is what it tries and where; it says what it could
# do and should not, or could not and should, and `checked` last. curl reads
# no settings of the owner's (-q comes first or not at all) and goes to the
# bridge's server itself: a proxy that is away would look like a wall.
WALL_PROBE = r'''for probe do
  place=${probe#*=}
  case ${probe%%=*} in
    read) if cat "$place" >/dev/null 2>&1; then echo "it can read $place"; fi;;
    write) if (: >"$place") 2>/dev/null; then echo "it can write $place"; fi;;
    desk) if ! { echo x >"$place" && cat "$place" >/dev/null; } 2>/dev/null; then
        echo "it cannot use $place"; fi;;
    git) if ! said=$(git -C "$place" cat-file -e HEAD 2>&1 >/dev/null)
      then echo "git does not work in $place ($(echo "$said" | head -n 1))"; fi;;
    start) if ! "$place" --version >/dev/null 2>&1; then echo "it cannot start $place"; fi;;
    net) if ! curl --version >/dev/null 2>&1; then echo "it cannot run curl, to try the network"
      elif curl -q -s --noproxy '*' --max-time 5 "$place" >/dev/null 2>&1
      then echo "it can reach the network"; fi;;
  esac
done
echo checked'''


def codex_wall_tried(whose, wall, folder, program, probes, writes):
    """Stop unless Codex's own sandbox, started in folder with the switches
    of whose wall, comes through probes (WALL_PROBE), can write at none of
    writes, reaches no server the bridge opens on this Mac for the moment,
    and can start program, as Codex does to write a file or open a picture
    for the job (codex_programs)."""
    listener = socket.socket()
    try:
        listener.bind(('127.0.0.1', 0))
        listener.listen()
        listener.setblocking(False)
        probes = [*probes, *(f'write={place}' for place in writes), f'start={program}',
                  f'net=http://127.0.0.1:{listener.getsockname()[1]}/']
        try:
            said = child_run([program, 'sandbox', *wall, '--', '/bin/sh', '-c', WALL_PROBE, 'wall',
                              *probes], timeout=PREFLIGHT_SECONDS, env=plain_environment(),
                             cwd=str(folder))
        except (OSError, subprocess.TimeoutExpired) as error:
            raise Stop(f'{whose} wall could not be tried ({error})') from error
        lines = said.stdout.splitlines()
        made = [place for place in writes if os.path.lexists(place)]
        with contextlib.suppress(BlockingIOError):
            listener.accept()[0].close()
            lines.insert(0, 'it can reach the network')
    finally:
        listener.close()
        for place in writes:
            with contextlib.suppress(OSError):
                os.unlink(place)
    if lines[-1:] != ['checked']:
        raise Stop(f'{whose} wall could not be tried: Codex\'s sandbox did not run the bridge\'s '
                   f'check to its end (exit {said.returncode}; '
                   f'{first_line(said.stderr)[:300] or "it said nothing"})')
    if made or len(lines) > 1:
        lines[-1:] = [f'it can write {place}' for place in made]
        words = [line.replace(os.path.expanduser('~'), '~') for line in lines]
        raise Stop(f'{whose} wall does not hold, so no job starts behind it: '
                   + '; '.join(dict.fromkeys(words))[:600])


def codex_job_wall_holds(checkout, wall, reads, write):
    """Stop unless Codex's own sandbox, given a job's switches, shuts what
    they shut: it is tried (codex_wall_tried) on a file in the bridge's
    cache and on Codex's settings; on writing in the owner's home folder,
    where the bridge keeps the clean guard, beside Codex's own program and,
    for a job that only reads, in the checkout and the temporary folders;
    and git must work there."""
    name = f'agent-bridge-probe-{secrets.token_hex(8)}'
    kept = Path(os.path.expanduser(CACHE)) / name
    writes = [str(Path(folder) / f'{name}-written') for folder in (
        os.path.expanduser('~'), guard_home(), Path(reads[0]).parent,
        *([] if write else dict.fromkeys(map(os.path.realpath, (
            checkout, *ROOM_SHUT, os.environ.get('TMPDIR') or '/tmp')))))]
    try:
        try:
            # In the cache too: a folder not made yet would pass for shut.
            guard_home().mkdir(parents=True, exist_ok=True)
            with open(kept, 'x') as file:
                file.write('not for a job\n')
        except OSError as error:
            raise Stop(f'the job\'s wall could not be tried ({error})') from error
        codex_wall_tried('the job\'s', wall, checkout, reads[0], [
            *(f'read={place}' for place in map(os.path.expanduser,
                                               (str(kept), CODEX_CONFIG, CODEX_HOOKS))
              if os.path.isfile(place)),
            f'git={checkout}'], writes)
    finally:
        with contextlib.suppress(OSError):
            os.unlink(kept)


def codex_beyond(given, record):
    """What Codex's record of a job says a turn of it could reach, or could
    not, beside what its wall gives, (folder or the name of a special one,
    access) pairs, as words. Codex adds a folder of its own, for its own
    small programs; and one it was given to read may not be there."""
    own, odd = Path(os.path.realpath(os.path.expanduser(CODEX_TEMPORARY))), []
    for policy in record['writes']:
        try:
            if policy['kind'] != 'restricted':
                raise TypeError
            had = {(place['value']['kind'] if place['type'] == 'special'
                    else os.path.realpath(place['path']), entry['access'])
                   for entry in policy['entries'] for place in [entry['path']]}
        except (TypeError, KeyError):
            odd.append('its record does not say, in a form the bridge knows, what a turn could '
                       'reach')
            continue
        odd += [f'{access} of {home_path(place)}' for place, access in sorted(had - given)
                if not (access == 'read' and own in Path(place).parents)]
        odd += [f'no {access} of {home_path(place)}' for place, access in sorted(given - had)
                if access != 'read']
    return list(dict.fromkeys(odd)) if record['writes'] else ['its record names no turn']


def codex_job_ran(args, checkout, reads, record):
    """What Codex's record of a job in checkout says it could reach that
    its wall does not give (codex_beyond), as a problem. Without a record,
    that is said already, where the run did not fail (codex_outcome)."""
    given = {('minimal', 'read'),
             (os.path.realpath(checkout), 'write' if args.write else 'read'),
             *((os.path.realpath(place), 'read') for place in reads),
             *((('slash_tmp', 'write'), ('tmpdir', 'write')) if args.write else ())}
    odd = codex_beyond(given, record) if record else []
    return [('unsafe-settings', 'the job did not run behind its wall as the bridge set it '
                                f'({"; ".join(odd)[:600]})')] if odd else []


# A room -----------------------------------------------------------------------


class Room:
    """A folder of its own for one line of Codex jobs that must see nothing
    else of the Mac: a designer who must not have seen today's screens,
    say. ROOMS/<name>/ (top) is a small git repository the bridge makes,
    where it keeps the job folders and its lock as in any checkout, and
    desk/ in it is all that Codex's commands can write, and all they can
    read but what a program needs to run (codex_wall). A room is kept, so
    a later job in it finds what the earlier ones made; a thread removes
    its folder once nothing needs it. A room left by a job that was
    refused is only an empty desk, which the next job uses. A folder that
    is not the bridge's own (ROOM_MARK) is left as it is."""

    # What may stand in top beside the desk: the bridge's own, and a file
    # the Finder leaves in any folder it shows.
    OWN = (ROOM_MARK, '.git', 'build', 'desk', '.DS_Store')
    # What Codex would read its settings, hooks and skills from, or take for
    # a repository of its own. Its sandbox lets no command make one.
    REFUSED = ('.git', '.codex', '.agents')

    def __init__(self, name):
        self.top = Path(os.path.expanduser(ROOMS)).resolve() / name
        self.desk = self.top / 'desk'

    def open(self):
        """Make the room the first time, hold it for this job, and check
        that it is only what the bridge made."""
        rooms = self.top.parent
        rooms.mkdir(parents=True, exist_ok=True)
        above = git(rooms, 'rev-parse', '--show-toplevel', check=False)
        if above:
            raise Stop(f'{rooms} is inside the repository {above}: a room must have none round it, '
                       'or what Codex reads there comes with it')
        for folder in (self.top, self.top / '.git', self.desk):
            if folder.is_symlink() or folder.exists() and not folder.is_dir():
                raise Stop(f'{folder} is not a plain folder, so what a job there could reach is '
                           'not known')
        try:
            self.top.mkdir()
        except FileExistsError:
            pass
        else:
            put_plain(self.top, ROOM_MARK, b'The agent bridge made this folder for its jobs.\n',
                      0o644)
        if read_regular(self.top / ROOM_MARK) is None:
            raise Stop(f'{self.top} is not a room the bridge made, so it changes nothing there: '
                       'give the room another name')
        if not (self.top / '.git').exists():
            git(self.top, 'init', '-q')
        hold_checkout(self.top)
        if not git(self.top, 'rev-parse', '--verify', '-q', 'HEAD', check=False):
            git(self.top, '-c', 'user.name=agent-bridge', '-c', 'user.email=agent-bridge',
                '-c', 'commit.gpgsign=false', 'commit', '-q', '--allow-empty', '-m',
                'A room for agent jobs')
        self.desk.mkdir(exist_ok=True)
        # Git is not asked of the desk: it leaves out what a job's own
        # .gitignore names, and stops at a file it cannot read (holds).
        put_plain(self.top, '.git/info/exclude', f'/desk/\n/build/\n/{ROOM_MARK}\n'.encode(),
                  0o644)
        strays = [name for name in sorted(os.listdir(self.top)) if name not in self.OWN]
        strays += [f'desk/{name}' for name in self.REFUSED if os.path.lexists(self.desk / name)]
        if strays:
            raise Stop(f'the room {self.top} holds {", ".join(strays[:4])}, which the bridge did '
                       'not put there and Codex may read its settings or rules from: look at it '
                       'and move it away')
        self.empty_temporary()

    def empty_temporary(self):
        """A new, empty folder for temporary files on the desk, where only
        what a job made can stand in its way."""
        try:
            folder = open_folder(self.top, ['desk'])
            try:
                with contextlib.suppress(FileNotFoundError):
                    remove_entry(folder, ROOM_TEMPORARY)
                os.mkdir(ROOM_TEMPORARY, 0o755, dir_fd=folder)
            finally:
                os.close(folder)
        except OSError as error:
            raise Stop(f'{self.desk / ROOM_TEMPORARY} could not be emptied ({error})') from error

    def holds(self):
        """Every file on the desk, and every folder with nothing in it, by
        its name in the room, with something that changes when it does, or
        when who may read, change or run it does; and the names of what
        could not be read. A link is itself, never what it leads to."""
        found, unread = {}, []

        def name(path):
            return os.path.relpath(path, self.top) + '/' * str(path).endswith('/')
        for folder, folders, files in os.walk(self.desk, onerror=lambda error: unread.append(
                name(error.filename or self.desk))):
            for path in [os.path.join(folder, entry) for entry in
                         (*files, *(entry for entry in folders
                                    if os.path.islink(os.path.join(folder, entry))),
                          *([] if folders or files else ['']))]:
                found[name(path)] = None
                with contextlib.suppress(OSError):
                    mode = os.lstat(path).st_mode
                    if stat.S_ISLNK(mode):
                        found[name(path)] = os.readlink(path)
                    elif not stat.S_ISREG(mode):
                        found[name(path)] = str(mode)
                    else:
                        summed = digest_regular(path)
                        found[name(path)] = summed and f'{mode} {summed}'
                if found[name(path)] is None:
                    unread.append(name(path))
        return found, unread

    def put(self, name, data):
        """Write a file on the desk, never through a link a job left."""
        put_plain(self.top, f'desk/{name}', data, 0o644)


def codex_wall(desk, reads, off, access='write'):
    """The settings Codex has for a room, by name: commands that read the
    desk, reads and what the system needs to run a program, write the desk
    alone, and reach no network; the few variables they are told, which
    keep the temporary files of zsh on the desk, keep node from a settings
    file it cannot read and will not start without, and say where its
    libraries are; no AGENTS.md read as instructions, since one there is an
    earlier job's; none of the program the owner has Codex start after each
    turn, since it would run outside the wall and be told what the job said;
    and the skills kept at off switched off. With access 'read' the desk is
    only read, for the check that Codex runs its hook. Codex's own profile
    of permissions, since its older sandbox lets a command read the whole
    Mac, with ROOM_SHUT shut by name."""
    programs = Path(os.path.expanduser(ROOM_PROGRAMS))
    path = [str(folder) for folder in (programs / name for name in ROOM_PROGRAM_FOLDERS)
            if folder.is_dir()] + ['/usr/bin', '/bin', '/usr/sbin', '/sbin']
    told = {'TMPDIR': str(desk / ROOM_TEMPORARY), 'PATH': os.pathsep.join(path),
            'TMPPREFIX': str(desk / ROOM_TEMPORARY / 'zsh'), 'OPENSSL_CONF': '/dev/null'}
    if (programs / ROOM_NODE_LIBRARIES).is_dir():
        told['NODE_PATH'] = str(programs / ROOM_NODE_LIBRARIES)
    return {
        'default_permissions': ROOM_PROFILE,
        f'permissions.{ROOM_PROFILE}.filesystem': {
            ':minimal': 'read', **dict.fromkeys(ROOM_SHUT, 'deny'),
            **dict.fromkeys(reads, 'read'), ':workspace_roots': {'.': access}},
        f'permissions.{ROOM_PROFILE}.network.enabled': False,
        'shell_environment_policy.include_only': list(ROOM_VARIABLES),
        'shell_environment_policy.set': told,
        # A login shell would read the owner's own shell settings first.
        'allow_login_shell': False,
        'project_doc_max_bytes': 0,
        'notify': [],
        'skills.config': [{'path': place, 'enabled': False} for place in off]}


def codex_setting(value):
    """A value as Codex's `-c` takes it: TOML, on one line."""
    if isinstance(value, dict):
        return '{' + ', '.join(
            f'{name if re.fullmatch(r"[A-Za-z0-9_]+", name) else codex_setting(name)}='
            f'{codex_setting(item)}' for name, item in value.items()) + '}'
    if isinstance(value, list):
        return '[' + ', '.join(codex_setting(item) for item in value) + ']'
    return json.dumps(value, ensure_ascii=False)


def codex_wall_odd(wall, settings):
    """The names of the settings of a wall (codex_wall, codex_job_settings)
    that are not so in settings, what Codex says it has with them, in
    order. Codex takes a switch it does not understand without a word, and
    adds what a table of the owner's holds to what the same table of a
    switch holds: a profile of permissions there by the wall's name could
    open it, and a variable it sets for every command comes after those the
    wall keeps back."""
    def said(value):  # Codex names all a table can hold, None where nothing is set
        return {name: said(item) for name, item in value.items() if item is not None} \
            if isinstance(value, dict) else value
    odd = []
    for name, value in wall.items():
        found = settings
        for part in name.split('.'):
            found = settings_table(found).get(part)
        found = said(found)
        if name == 'shell_environment_policy.set':  # no command is told of any other
            found = {part: settings_table(found)[part] for part in ROOM_VARIABLES
                     if part in settings_table(found)}
        if name != 'skills.config' and found != value:  # its skills say whether it took that
            odd.append(name)
    told = settings_table(settings_table(settings.get('shell_environment_policy')).get('set'))
    odd += [f'shell_environment_policy.set.{variable}' for variable in told
            if named_as(wall.get('shell_environment_policy.exclude', ()), variable)]
    name = wall['default_permissions']
    profile = said(settings_table(settings_table(settings.get('permissions')).get(name)))
    if not odd and ({*profile} != {'filesystem', 'network'}
                    or profile['network'] != {'enabled': False}):
        odd.append(f'permissions.{name}')
    return odd


def codex_still_on(switches, settings):
    """What Codex says is on (settings, what it has with the switches of a
    room's job, codex_tool_set) that a room never has: an MCP server of the
    owner's, which would run outside the wall, and a feature those switches
    turn off. Codex names each server, and none is started to ask."""
    features = settings_table(settings.get('features'))
    return [*(f'the MCP server {name}' for name, server in
              sorted(settings_table(settings.get('mcp_servers')).items())
              if settings_table(server).get('enabled') is not False),
            *(feature for switch, feature in zip(switches, switches[1:])
              if switch == '--disable' and features.get(feature) is not False)]


def codex_room_wall(args, room, tools):
    """The switches that close room for this job (codex_wall), the same with
    the desk only to be read, and the folders they let it read, once a
    Codex started with them says that every setting is as they set it; that
    no MCP server of the owner's is on, nor a feature the job has not;
    that exactly the skills of the brief's plugins are on, and its picture
    maker's when it has one; and that it would run no hook but the
    guard's, since it starts a hook outside the wall, which could then read
    for the job what the room keeps from it. The switches turn off every
    other hook, for this job alone and by the name Codex gives it, so the
    owner's settings stay as they are."""
    def wanted(skill):
        _path, name, plugin, whose, _on = skill
        return plugin in tools.plugins if plugin else (
            whose == 'system' and name == PICTURE_MAKER_SKILL and IMAGES in args.tools)

    def stranger(hook):
        if not isinstance(hook['key'], str):
            raise TypeError
        return hook['enabled'] and not (
            hook['pluginId'] is None and codex_guard_in(hook['command'])
            and os.path.realpath(hook['sourcePath'])
            == os.path.realpath(os.path.expanduser(CODEX_HOOKS)))
    switches = codex_tool_set(args, tools)
    with CodexServer(room.desk, switches) as server:
        skills = codex_skills(server)
        off = {hook['key']: {'enabled': False} for hook in codex_hooks(server, stranger)}
    reads = [*codex_programs(), *(place for place in (*ROOM_READS,
                                                      os.path.expanduser(ROOM_PROGRAMS))
                                  if os.path.isdir(place)),
             *(skill_folder(skill[0]) for skill in skills if wanted(skill))]
    reads = list(dict.fromkeys(os.path.realpath(place) for place in reads))
    closed = [skill[0] for skill in skills if not wanted(skill)]
    settings = codex_wall(room.desk, reads, closed)
    wall, still = [codex_switched(given)
                   # Of the hooks Codex is asked by itself below: it adds the
                   # owner's own trust to what this sets.
                   + (['-c', f'hooks.state={codex_setting(off)}'] if off else [])
                   for given in (settings, codex_wall(room.desk, reads, closed, access='read'))]
    with CodexServer(room.desk, [*switches, *wall]) as server:
        said = codex_settings(server)
        odd, on = codex_wall_odd(settings, said), codex_still_on(switches, said)
        if odd:
            raise Stop(f'in a room Codex would have other settings than the bridge gave it '
                       f'({", ".join(odd)}), so no job starts in it: the owner\'s own settings '
                       f'({CODEX_CONFIG}) add to them, or this version of Codex needs a change to '
                       'the bridge')
        hooks = [f'{hook.get("eventName")} of {hook["pluginId"] or home_path(hook["sourcePath"])}'
                 for hook in codex_hooks(server, stranger)]
        odd = [skill[1] for skill in codex_skills(server) if skill[4] != wanted(skill)]
    if on:
        raise Stop(f'Codex says {", ".join(on[:6])} would be on in the room with the bridge\'s '
                   'switch for it off, and it could reach what the room keeps from the job, so no '
                   'job starts in it: this version of Codex needs a change to the bridge')
    if hooks:
        raise Stop('Codex would still run a hook beside the guard\'s '
                   f'({", ".join(dict.fromkeys(hooks))}) with the bridge\'s switch for it off, and '
                   'a hook runs outside the room\'s wall, so no job starts in it: it is one that '
                   'no run can switch off, or this version of Codex needs a change to the bridge')
    if odd:
        raise Stop('Codex did not take the bridge\'s switches for a room\'s skills: with them '
                   f'{", ".join(sorted(odd)[:6])} would be on or off when it should not, so this '
                   'version of Codex needs a change to the bridge')
    return wall, still, reads


def codex_wall_holds(room, wall, reads):
    """Stop unless Codex's own sandbox, given the room's switches, keeps a
    command to the desk: it is tried (codex_wall_tried) on a file beside
    the desk, one in each folder of ROOM_SHUT, Codex's settings and this
    repository in the owner's clone; on writing beside the desk, in those
    folders, where the bridge keeps the clean guard and beside Codex's own
    program; and the desk must be there to use."""
    name = f'agent-bridge-probe-{secrets.token_hex(8)}'
    beside = room.top / '.git' / name
    shared = [Path(folder) / name for folder in ROOM_SHUT]
    writes = [str(folder / f'{name}-written') for folder in
              (room.top, *map(Path, ROOM_SHUT), guard_home(), Path(reads[0]).parent)]
    kept = [os.path.expanduser(place) for place in (CODEX_CONFIG, CODEX_HOOKS,
                                                    f'{OWNER_CHECKOUT}/AGENTS.md')]
    try:
        for place in (beside, *shared):
            with open(place, 'x') as file:  # never into one that is there
                file.write('not for a room\n')
        codex_wall_tried('the room\'s', wall, room.desk, reads[0], [
            *(f'read={place}' for place in (beside, *shared, *kept) if os.path.isfile(place)),
            f'desk={room.desk / ROOM_TEMPORARY / "agent-bridge-probe"}'], writes)
    finally:
        for place in (beside, *shared):
            with contextlib.suppress(OSError):
                os.unlink(place)


def codex_room_ran(args, room, reads, record):
    """What Codex's record of a room's job says it had that the room does
    not give, as problems: for every turn, exactly the folders of the wall
    (codex_beyond), and no skill but the plugins' and the picture maker's.
    Without a record, that is said already, where the run did not fail
    (codex_outcome)."""
    if record is None:
        return []
    odd = codex_beyond({('minimal', 'read'), (os.path.realpath(room.desk), 'write'),
                        *((os.path.realpath(place), 'deny') for place in ROOM_SHUT),
                        *((os.path.realpath(place), 'read') for place in reads)}, record)
    problems = []
    if odd:
        problems.append(('unsafe-settings', 'the job did not run behind the room\'s wall as the '
                         f'bridge set it ({"; ".join(odd)[:600]})'))
    skills = [name for name in record['skills']
              if name != PICTURE_MAKER_SKILL or IMAGES not in args.tools]
    if skills:
        problems.append(('connectors-on', 'Codex was offered skills the room switches off ('
                                          + ', '.join(dict.fromkeys(skills[:8])) + ')'))
    return problems


def whole_picture(data):
    """Whether data, a picture's file, is all there, by the end its form
    has; False for a form the bridge does not know."""
    if data[:4] == b'RIFF':  # a WebP picture, by its own length: its first part is VP8's
        length = int.from_bytes(data[4:8], 'little')
        return data[8:15] == b'WEBPVP8' and 12 < length <= len(data) - 8
    return any(data.startswith(begins) and data.endswith(ends) for begins, ends in PICTURE_FORMS)


class RoomPictures:
    """Brings each picture Codex's picture maker makes onto the desk while
    the job runs. Codex saves them in its own folder, one folder for each
    conversation, a helper of the job's among them, where a room's commands
    read nothing: it holds other conversations' pictures too. Each keeps
    the file name Codex gave it, which Codex tells the agent."""

    def __init__(self, room, out):
        self.room, self.out, self.thread, self.problem = room, out, None, None
        self.brought, self.waiting = {}, []

    def look(self, within=None):
        """Copy each picture that is new or has changed, once it is whole:
        the job takes one that is there for finished. While the job runs
        (within, the seconds it has left) the look gives way between one
        file and the next, to a stop or once those are over, so neither
        waits for it; the last look, after the job, sees everything."""
        until = None if within is None else time.monotonic() + within

        def give_way():
            return until is not None and (bool(STOPS) or time.monotonic() >= until)
        try:
            self.thread = self.thread or read_codex_stream(self.out / 'output.txt')['thread']
            if not self.thread or not re.fullmatch(r'[0-9A-Za-z-]{8,64}', self.thread):
                return
            made = Path(os.path.expanduser(CODEX_PICTURES))
            self.problem, self.waiting = None, []  # what counts is the last look
            for path in [path for thread in codex_threads(self.thread, give_way)
                         if (made / thread).is_dir() for path in sorted((made / thread).iterdir())]:
                if give_way():
                    return
                if path.suffix.lower() not in PICTURE_ENDINGS:
                    continue
                about = path.lstat()
                about = (about.st_size, about.st_mtime_ns)
                if self.brought.get(path) == about:
                    continue
                data = picture_in(CODEX_PICTURES, str(path))
                if data is None or not whole_picture(data):
                    self.waiting.append(path.name)
                    continue
                self.room.put(f'{ROOM_PICTURES}/{path.name}', data)
                self.brought[path] = about
        except OSError as error:
            self.problem = ('picture-missing', 'a picture could not be put where the job could '
                                               f'use it ({error})')

    def problems(self):
        """What the last look, after the job, left undone."""
        never = [('picture-missing', f'{len(self.waiting)} of the pictures Codex made never came '
                                     'to the desk, since the bridge could not tell that it was '
                                     f'whole ({", ".join(self.waiting[:4])})')]
        return [self.problem, *(never if self.waiting else ())]


def codex_room(args):
    """A Codex job in a room (Room): the brief and what earlier jobs left
    there are all it can see. Held and checked like any other job, behind
    a wall that is tried before it (codex_wall_holds) and read back from
    Codex's record after it (codex_room_ran)."""
    brief_settings(args)
    room = Room(args.room)
    room.open()
    model, effort, tools, lowest = codex_preflight(args, room.desk)
    room_takes_no(tools.servers_on(args))  # whatever the plugins said of themselves
    wall, still, reads = codex_room_wall(args, room, tools)
    codex_wall_holds(room, wall, reads)
    with SetUp() as setup:
        clean = codex_guard_checks(setup, room.desk, model, lowest, tools, still, room=True)
        out = make_job_folder(room.top, 'codex', 'room')
        setup.made(functools.partial(drop_job_folder, out))
        room.put(ROOM_BRIEF, (args.job_text.strip() + '\n').encode())
        prompt = ROOM_PREAMBLE.format(folder=room.desk, brief=ROOM_BRIEF, temporary=ROOM_TEMPORARY,
                                      place=codex_place(args, tools, room=True)) \
            + args.job_text.strip() + '\n'
        write_in(out, 'brief.md', prompt)
        answer = answer_folder(room.top)
        setup.made(functools.partial(shutil.rmtree, answer))
        command = [reads[0], 'exec', *wall, '-c', 'approval_policy="never"',
                   *codex_switches(args, model, effort, tools), '-C', str(room.desk),
                   '--json', '-o', str(answer / 'result.md'), prompt]
        write_command(out, command[:-1] + ['<brief.md>'], room.desk)
        room.empty_temporary()  # of what the checks above left there
        before, (held, unread) = git_state(room.top), room.holds()
        if unread:
            raise Stop(f'{len(unread)} of the files and folders on the desk could not be read '
                       f'({", ".join(name[:80] for name in unread[:4])}), so what the job changes '
                       'there could not be told: look at them and move them away')
        start_output(out)
        announce_job(out, 'codex', 'room')
    pictures = RoomPictures(room, out)
    try:
        result = run(command, room.desk, out, args.timeout,
                     pictures.look if IMAGES in args.tools else None)
        final = read_answer(answer / 'result.md')
        write_in(out, 'result.md', final)
    finally:  # an error in reading Codex's answer never skips these
        try:
            shutil.rmtree(answer, ignore_errors=True)
        finally:
            guard_notes, guard_problems = end_clean_guard(room.desk, clean, out, restore=False)
    extra, problems = (codex_results(
        args, out, model, effort, 'workspace-write', final, result[0], room.desk, tools,
        functools.partial(codex_room_ran, args, room, reads))
        if result[2] != 'not-started' else ({}, []))
    problems.append(undone_problem(extra, final, result[0]))
    guard_problems += end_read_registration(room.desk, clean, guard_notes, False)
    problems += [*guard_problems, hook_changes(room.desk, clean['hooks'], False),
                 *pictures.problems()]
    if str(out) not in MAY_STILL_RUN:
        try:
            room.empty_temporary()
        except Stop as error:
            problems.append(('unreadable', f'the bridge could not tidy the room after the job '
                                           f'({error})'))
    holds, unread = room.holds()
    if unread:
        problems.append(('unreadable', f'{len(unread)} of the files and folders on the desk could '
                                       'not be read after the job ('
                                       + ', '.join(name[:80] for name in unread[:4]) + ')'))
    changed = sorted(name for name in {*held, *holds}
                     if name not in held or name not in holds or held[name] != holds[name])
    return out, finish(out, room.top, before, result,
                       {'agent': 'codex', 'kind': 'room', 'read_only': False,
                        'room': home_path(room.desk), 'changed_files': changed, **extra,
                        **guard_notes},
                       problems)


# agy -------------------------------------------------------------------------

AGY_SLUG = re.compile(r'^[a-z0-9][a-z0-9.-]{0,79}$')
AGY_ID = re.compile(r'^[0-9A-Za-z-]{8,64}$')
# A name one of agy's permission rules, mcp(server/tool), can carry. A
# service names its own tools, so one could be written as a rule is.
AGY_RULE_NAME = re.compile(r'^[^()*,/\x00-\x1f]+\Z')


def agy_usage():
    """agy's quota groups from `agy usage --json`, which never starts a
    sign-in (a not-signed-in `agy -p` opens a browser on the owner's
    screen, so the bridge asks this first and never runs a job without
    it)."""
    said = run_quiet(['agy', 'usage', '--json'])
    words = (said.stdout + '\n' + said.stderr).strip()
    if said.returncode != 0:
        if 'sign in' in words.lower() or 'signed in' in words.lower():
            raise Stop('agy is not signed in: on the Mac, run `agy` in Terminal once and finish '
                       'its sign-in in the browser it opens, then hand the job off again')
        raise Stop(f'could not read agy\'s usage (`agy usage --json`, exit {said.returncode}): '
                   f'{first_line(words)}')
    try:
        groups = json.loads(said.stdout)['command']['data']['groups']
        if not isinstance(groups, list):
            raise TypeError
    except (ValueError, KeyError, TypeError):
        raise Stop('could not read agy\'s usage (`agy usage --json` printed something the bridge '
                   'does not know)')
    return [group for group in groups if isinstance(group, dict)]


def agy_models():
    """agy's models as they are now: slug -> the name agy shows."""
    said = run_quiet(['agy', 'models'])
    models = {}
    for line in said.stdout.splitlines():
        slug, tab, display = line.partition('\t')
        if tab and AGY_SLUG.match(slug.strip()):
            models[slug.strip()] = display.strip()
    if said.returncode != 0 or not models:
        raise Stop(f'could not read agy\'s models (`agy models`, exit {said.returncode}): '
                   f'{first_line(said.stderr) or first_line(said.stdout)}')
    return models


def agy_level(slug):
    """The effort a model's slug names (gemini-4-neon-high: high), or None
    (the Orchestrator models, whose levels come from Antigravity's
    Orchestrator Settings)."""
    return next((level for level in AGY_EFFORTS if slug.endswith(f'-{level}')), None)


def choose_agy_model(args, models):
    """The model for an agy job: one agy offers now. agy's effort is part
    of the model's name; an effort named beside a family picks that
    model (gemini-4-neon with effort xhigh: gemini-4-neon-xhigh), and one
    that disagrees with the model's own is refused. Orchestrator takes no
    effort (Antigravity's models page: /effort does not apply to it)."""
    if not args.model:
        raise Stop('name the model for this agy job (--model, or "model:" in the brief\'s front '
                   f'matter); agy offers {", ".join(models)}')
    slug = args.model
    if slug not in models and args.effort and f'{slug}-{args.effort}' in models:
        slug = f'{slug}-{args.effort}'
    if slug not in models:
        raise Stop(f'agy does not offer {args.model!r} now; it offers {", ".join(models)}')
    level = agy_level(slug)
    if args.effort and args.effort != level:
        if level is None:
            raise Stop(f'{slug} takes no effort: Orchestrator\'s planner and executor levels come '
                       'from Antigravity\'s Orchestrator Settings; leave effort out')
        raise Stop(f'{slug} runs at effort {level}, not {args.effort}; name the model for the '
                   'effort you want')
    return slug, level


def agy_group(groups, display):
    """The quota group agy's usage lists the model under, by the names in
    its description ("Models within this group: Gemini 4 Neon, ...")."""
    family = re.sub(r' \((Low|Medium|High|XHigh|Max)\)$', '', display)
    for group in groups:
        names = [name.strip() for name in str(group.get('description', '')).partition(':')[2]
                 .split(',')]
        if display in names or family in names:
            return group
    return None


def agy_quota_problem(group):
    """None while every limit of the group has some left; otherwise which
    is used up and when it resets. agy leaves a zero out of its JSON, so a
    limit with no `remaining_fraction` has none left."""
    for bucket in group.get('buckets') or []:
        if not isinstance(bucket, dict):
            continue
        left = bucket.get('remaining_fraction', 0)
        if not isinstance(left, (int, float)) or left <= 0:
            return (f'agy\'s {bucket.get("name") or bucket.get("id")} for {group.get("name")} is '
                    f'used up (it resets {bucket.get("reset_time") or "at a time agy does not say"})')
    return None


def agy_plugins():
    """The plugins installed in agy, by name: whether each is on, and the
    MCP servers it brings, by the names agy runs them under (the plugin's
    own and the server's, `mobbin_mobbin`; agy 1.6.6). Asked in the home
    folder, so no folder's own settings change the answer."""
    said = run_quiet(['agy', 'plugin', 'list', '--json'], cwd=os.path.expanduser('~'))
    try:
        if said.returncode != 0:
            raise ValueError
        return {entry['name']: (entry['enabled'] is True, [
            f'{entry["name"]}_{server}' for server in entry.get('mcpServers') or []])
                for entry in json.loads(said.stdout)}
    except (ValueError, KeyError, TypeError, AttributeError):
        raise Stop('could not read agy\'s plugins (`agy plugin list --json`, exit '
                   f'{said.returncode}, printed something the bridge does not know: '
                   f'{first_line(said.stderr) or first_line(said.stdout) or "nothing"})')


def agy_own_servers():
    """The MCP servers the owner gave agy by hand, beside its plugins'."""
    path = Path(os.path.expanduser(AGY_SERVERS))
    if not path.exists():
        return []
    try:
        return sorted(json.loads(path.read_text(encoding='utf-8'))['mcpServers'])
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise Stop(f'could not read agy\'s MCP servers in {AGY_SERVERS} '
                   f'({type(error).__name__}: {error})')


def agy_seen_tools():
    """Each MCP server agy has reached on this Mac, and its tools' names,
    as agy keeps them. They say what a tool is for and takes, and nothing
    of whether it only reads (agy 1.6.6)."""
    base = Path(os.path.expanduser(AGY_TOOLS))
    try:
        return {folder.name: sorted(file.stem for file in folder.glob('*.json'))
                for folder in sorted(base.iterdir()) if folder.is_dir()}
    except OSError:
        return {}


class AgyTools:
    """What one agy job has beyond its sandbox: the plugins its brief names
    (plugins) and every other installed one, hidden from it (hidden); the
    MCP servers those plugins bring and the brief names, each with its
    tools' names (servers), and the tools of each the job may use
    (allowed); and every other server agy knows (others)."""

    def __init__(self, plugins=(), hidden=(), servers=None, allowed=None, others=()):
        self.plugins, self.hidden, self.others = list(plugins), list(hidden), list(others)
        self.servers, self.allowed = servers or {}, allowed or {}

    def may(self, server, tool):
        return tool in self.allowed.get(server, []) or '*' in self.allowed.get(server, [])

    def names(self):
        """The tools the job may use, as agy names them."""
        return [f'{server}/{tool}' for server, tools in self.allowed.items() for tool in tools]

    def rules(self):
        """agy's permission rules for MCP tools, as (allow, deny). A call
        that no rule names ends the whole run, and one a rule denies is
        refused and the run goes on (agy 1.6.6), so what the job does not
        have is denied by name: a rule for all of them would win over the
        ones it has. A server the job does not have, under a name no rule
        can carry, is left for no rule to name."""
        if not self.servers:
            return [], ['mcp(*)']
        return ([f'mcp({name})' for name in self.names()],
                [f'mcp({server}/{tool})' for server, tools in self.servers.items()
                 for tool in tools if not self.may(server, tool)]
                + [f'mcp({server}/*)' for server in self.others if AGY_RULE_NAME.match(server)])


def agy_tools(args):
    """An agy job's AgyTools, from agy's own lists, or Stop where the brief
    names a plugin, a server or a tool agy does not have, or a server and
    none of its tools: agy does not say which tools only read, so a job
    uses the ones its brief names and no other."""
    installed, own, seen = agy_plugins(), agy_own_servers(), agy_seen_tools()
    plugins = []
    for name in args.plugins:
        found = [name] if name in installed else [
            plugin for plugin in sorted(installed) if plain_name(plugin) == plain_name(name)]
        if len(found) != 1:
            raise Stop(f'the brief names the plugin {name!r}, which '
                       + (f'more than one of agy\'s could be: name one of {", ".join(found)}'
                          if found else 'agy does not have; it has '
                          f'{", ".join(sorted(installed)) or "none"}. A new one is the owner\'s '
                          'to add in Antigravity'))
        if not installed[found[0]][0]:
            raise Stop(f'the brief names the plugin {found[0]}, which is switched off in agy, and '
                       'agy has no switch for one job: the owner turns it on in Antigravity')
        plugins += [plugin for plugin in found if plugin not in plugins]
    unknown = [name for name in args.mcp if name not in own]
    if unknown:
        raise Stop(f'the brief names MCP servers agy does not have ({", ".join(unknown)}); beside '
                   f'its plugins\' it has {", ".join(own) or "none"}')
    servers, nicknames = {name: seen.get(name, []) for name in args.mcp}, []
    for plugin in plugins:
        brings = installed[plugin][1]
        servers.update({name: seen.get(name, []) for name in brings})
        if len(brings) == 1:  # as a person would write it: mobbin/search_screens
            nicknames.append((plugin, brings[0]))
    # agy runs each server under one name and goes by it in its rules, so
    # leave given to one of two that share it would be given to both.
    brought = [*own, *(name for _on, brings in installed.values() for name in brings)]
    twice = [name for name in servers if brought.count(name) > 1]
    if twice:
        raise Stop(f'two MCP servers in agy are both named {twice[0]} ('
                   + ' and '.join([*(['one the owner added'] if twice[0] in own else []),
                                   *(f'one of the plugin {plugin}' for plugin, (_on, brings)
                                     in sorted(installed.items()) if twice[0] in brings)])
                   + '), so what the job may do with one cannot be told from the other: the owner '
                   'renames or removes one in Antigravity')
    for server, tools in servers.items():
        odd = [f'the MCP server {server} has a tool named {tool!r}' for tool in tools
               if not AGY_RULE_NAME.match(tool)]
        if not AGY_RULE_NAME.match(server):
            odd = [f'an MCP server is named {server!r}']
        if odd:
            raise Stop(f'{odd[0]}, which agy\'s permission rules cannot carry, so what the job may '
                       'do with it cannot be held to its brief')
    allowed = {}
    for named in server_tools(args):
        home, tool = tool_home(named, servers, nicknames), named.split('/')[1]
        if tool != '*' and tool not in servers[home]:
            raise Stop(f'the brief lets the job use {named}, but {home} has no tool {tool}; it '
                       f'has {", ".join(servers[home]) or "none agy has kept a list of yet"}')
        allowed.setdefault(home, []).append(tool)
    for server in servers:
        if server not in allowed:
            raise Stop(f'the brief gives the job the MCP server {server} and names none of its '
                       'tools, and agy does not say which only read: name the ones the job needs '
                       f'in "tools:" ({server}/TOOL, or {server}/* for all of them); it has '
                       f'{", ".join(servers[server]) or "none agy has kept a list of yet"}')
    others = {name for _on, brings in installed.values() for name in brings} | {*own, *seen}
    return AgyTools(plugins, sorted(set(installed) - set(plugins)), servers, allowed,
                    sorted(others - set(servers)))


def agy_place(args, tools):
    """What the brief's preamble says an agy job may do and has."""
    def named(what, names):
        return f'only these {what}: {", ".join(names)}' if names else f'no {what}'
    images = IMAGES in args.tools
    words = '; '.join((named('plugins', tools.plugins), named('MCP servers', list(tools.servers)),
                       'a picture maker' if images else 'no picture to make'))
    return (AGY_PLACE.format(tools=words, sites=', '.join(args.sites), writes='only inside it, outside its git folder'
                             if args.write else 'nothing')
            + (AGY_TOOLS_ALLOWED.format(allowed=', '.join(tools.names())) + SERVICE_NOTICES
               if tools.servers else '')
            + (PICTURES_KEPT if images else ''))


def agy_plugins_aside(checkout):
    """Where the bridge keeps AGY_PLUGINS as it was while a job has its own
    list there: outside the checkout, as its other records are."""
    name = hashlib.sha256(str(checkout).encode()).hexdigest()[:40]
    return Path(os.path.expanduser(CACHE)) / 'agy-plugins' / f'{name}.json'


def agy_plugins_kept(checkout):
    """AGY_PLUGINS as it is in agy's folder, for put_back_agy_plugins (None
    for no file), or Stop for one the bridge could not put back: a link, or
    a file it cannot read, which a job would replace and then remove. A
    list still set aside is from a job that was cut short with its bridge
    (the Mac lost power), so what is in the folder is that job's: the one
    set aside is put back first (CodeRabbit, on #168)."""
    aside = agy_plugins_aside(checkout)
    data = read_unlinked(aside)
    if os.path.lexists(aside):
        try:
            if data is None:
                raise ValueError('it is no plain file, or not one the bridge may read')
            kept = json.loads(data)
            before = kept['file'] and (base64.b64decode(kept['file'][0]), int(kept['file'][1]))
        except (ValueError, KeyError, IndexError, TypeError) as error:
            raise Stop(f'{aside} should hold {AGY_PLUGINS} of {checkout} as it was before a job '
                       f'that was cut short, and the bridge cannot read it ({error}): look at '
                       'both files, then remove it')
        put_back_agy_plugins(checkout, before)
    before = read_plain(checkout, AGY_PLUGINS)
    if before is None and os.path.lexists(checkout / AGY_PLUGINS):
        raise Stop(f'{AGY_PLUGINS} in {checkout} is not a plain file it can read and put back, and '
                   'every job writes its own list of plugins there: move it away first')
    return before


def hide_agy_plugins(checkout, tools, before):
    """Hide from agy, in its folder, every plugin the job does not have:
    agy reads the names in AGY_PLUGINS and offers the model nothing of
    them, and no switch of a run does (agy 1.6.6). What is there now
    (before, from agy_plugins_kept) is set aside first."""
    aside = agy_plugins_aside(checkout)
    file = before and (base64.b64encode(before[0]).decode(), before[1])
    try:
        aside.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        put_plain(aside.parent, aside.name,
                  json.dumps({'folder': str(checkout), 'file': file}).encode(), 0o600)
        put_plain(checkout, AGY_PLUGINS,
                  (json.dumps({'exclude': tools.hidden}, indent=2) + '\n').encode(), 0o644)
    except OSError as error:
        raise Stop(f'the bridge could not write {AGY_PLUGINS} in {checkout}, which keeps the '
                   f'plugins the job does not have from agy ({error})')


def put_back_agy_plugins(checkout, before):
    """Put AGY_PLUGINS back as it was before the job (before, from
    read_plain; None for no file), or Stop."""
    try:
        if before is not None:
            put_plain(checkout, AGY_PLUGINS, *before)
        else:
            try:
                folder = open_folder(checkout, AGY_PLUGINS.split('/')[:-1])
                try:
                    os.unlink(AGY_PLUGINS.split('/')[-1], dir_fd=folder)
                finally:
                    os.close(folder)
            except FileNotFoundError:
                pass
        agy_plugins_aside(checkout).unlink(missing_ok=True)
    except OSError as error:
        raise Stop(f'the bridge could not take its {AGY_PLUGINS} out of {checkout} ({error}): agy '
                   'started there by hand has only this job\'s plugins until it is removed')


def agy_refusal_line(why):
    """The shell line that refuses the call agy is about to make."""
    return "printf '%s\\n' " + shlex.quote(json.dumps({
        'decision': 'deny', 'reason': f'Brickson guard hook: {why}'}))


def agy_hook_line(adapter, log=None):
    """The shell line agy runs before each tool call: the bridge's hook
    program (AGY_HOOK) asking adapter, noting the call in log. Its answer is
    passed on only once the program has ended well, and one refusal is
    printed in its place when it has not, since agy takes no answer, or two,
    for leave to run the call."""
    program = shlex.join(['python3', '-I', str(guard_home() / 'agy' / 'hook.py'), str(adapter),
                          *([str(log)] if log else [])])
    refusal = agy_refusal_line('it could not run, so this call is refused.')
    return f'said=$({program}) && printf \'%s\\n\' "$said" || {refusal}'


class AgyHook:
    """agy's guard hook, in agy's folder, which the bridge holds
    (hold_agy_folder). It runs the guard and its adapter from a clean copy
    of commit, origin/main's in clone, the owner's, and nothing of it but
    the one file that names it (AGY_HOOKS) sits where agy works: the copy,
    the program (AGY_HOOK) and the job's log are in the guard store, which
    a job's settings keep it out of (agy_settings), as they do the folder
    that file is in. Between jobs the same hook stays, without a log, for a
    session the owner starts there; when what it runs changed during a job
    (broken), one that refuses every call stays instead. Making it is all
    there is to installing it, so no one copies a file into place."""

    broken = False

    def __init__(self, checkout, clone, commit):
        self.checkout, self.commit, self.log = checkout, commit, None
        prune_guard_copies()
        guard, self.blobs = clean_guard(clone, commit)
        self.copy = guard.parents[2]
        put_plain(guard_home(), 'agy/hook.py', AGY_HOOK.encode(), 0o444)
        record_commit(agy_hook_record(), commit)
        self.write()

    def command(self):
        """The line agy runs, for the job that has started or for none."""
        if self.broken:
            return agy_refusal_line('what it runs changed while a job ran, so it refuses every '
                                    'call until `python3 scripts/agent-bridge.py status` has '
                                    'made it again.')
        return agy_hook_line(self.copy / GUARD_COPY[-1], self.log)

    def settings(self):
        """AGY_HOOKS as it should be now: the hook before every tool and
        nothing else, as (bytes, mode)."""
        return (json.dumps({'brickson-guard': {'PreToolUse': [{'matcher': '*', 'hooks': [{
            'type': 'command', 'command': self.command(), 'timeout': AGY_HOOK_SECONDS}]}]}},
            indent=2) + '\n').encode(), 0o644

    def write(self):
        try:
            put_plain(self.checkout, AGY_HOOKS, *self.settings())
        except OSError as error:
            raise Stop(f'the bridge could not write {AGY_HOOKS} in {self.checkout}, which is '
                       f'agy\'s guard hook ({error})') from error

    def refuses(self):
        """guard_refuses of the hook, run as agy runs it."""
        return guard_refuses(['sh', '-c', self.command()], 'antigravity', self.checkout)

    def start(self):
        """Give the job about to start the hook with a log of its own, and
        see it refuse, allow and note both; Stop when it does not."""
        for left in (guard_home() / 'agy').glob('job-*.jsonl'):  # of a bridge that was killed
            left.unlink()
        handle, log = tempfile.mkstemp(prefix='job-', suffix='.jsonl', dir=guard_home() / 'agy')
        os.close(handle)
        self.log = Path(log)
        self.write()
        problem = self.refuses()
        if not problem and [said for _call, said in self.calls()] != ['deny', 'allow']:
            problem = 'it did not note in its log the two calls it was asked about'
        if problem:
            raise Stop(f'agy\'s guard hook: {problem}')
        os.truncate(self.log, 0)

    def end(self):
        """The hook without a log again, once the job has ended, or was not
        started. Returns what happened to the job's, for summary.json, and
        the job's problems when it, or what it runs, was changed: looked at
        first, so the hook put back never names what the job changed."""
        changed = read_plain(self.checkout, AGY_HOOKS) != self.settings()
        problems = [problem for problem in (
            copy_changed(self.commit, self.copy, self.blobs), self.program_changed()) if problem]
        self.broken = bool(problems)
        log, self.log = self.log, None
        try:
            self.write()
        except Stop as error:
            return (f'not put back: {error}', [
                *problems, ('changed its own guard hook, and ' if changed else '')
                + f'{error}: agy started there by hand may run unguarded until the next job, '
                'or `status`, puts it back'])
        finally:
            self.log = log
        if changed:
            problems.append(f'changed its own guard hook ({AGY_HOOKS}); the bridge put it back')
        if self.broken:
            return ('put back as one that refuses every call, until the next job, or `status`, '
                    'has made what it runs again', problems)
        return 'changed by the job and put back' if changed else 'unchanged', problems

    def program_changed(self):
        if read_plain(guard_home(), 'agy/hook.py') == (AGY_HOOK.encode(), 0o444):
            return None
        return ('the program of agy\'s guard hook changed while the job ran; the next job writes '
                'it again')

    def undo(self):
        """Take start() back, for a job that never ran."""
        _hook, problems = self.end()
        with contextlib.suppress(OSError):
            if self.log:
                self.log.unlink()
        if problems:
            raise Stop('; '.join(problems))

    def calls(self):
        """The calls in the job's log, each as (the call, its answer or
        None), or None for a log that is gone or not as the hook writes it."""
        data = read_regular(self.log)
        try:
            entries = [json.loads(line) for line in data.splitlines()]
            said = {entry['answered']: entry['decision'] for entry in entries
                    if 'answered' in entry}
            calls = [(entry, said.get(entry['asked'])) for entry in entries if 'asked' in entry]
            hash(tuple((call.get('conversation'), call.get('step')) for call, _said in calls))
            return calls
        except (AttributeError, ValueError, KeyError, TypeError):
            return None

    def others(self, conversation):
        """The conversations the hook was asked about but the job's own: its
        helper agents', whether or not agy's records name them."""
        return list(dict.fromkeys(call.get('conversation') for call, _said in self.calls() or []
                                  if call.get('conversation') != conversation))

    def judged(self, out, records, seen, ended, done):
        """What the job's log says, once it is over: summary.json's fields,
        and the problems it shows, as (outcome, words). Its lines are kept
        in the job folder (GUARD_CALLS). agy runs a call whose hook fails,
        so each call in agy's own records (records, agy_transcript) must be
        one the guard was asked about, by its conversation and its number
        there, and one that ran must have its leave (unjudged). None of a
        record's steps may be missing (seen: the steps agy's stream has of a
        conversation, each with whether it says a call ended there), and no
        call the hook was asked about without an answer, but in a job that
        did not end by itself (ended), which may have been stopped between
        the two. The last calls a job made can be without their results,
        cut short by its end, unless agy's stream says one ended, or that
        the job did all it was asked (done): then a result is missing, and
        whether the call ran is not known (none of 119 conversations on the
        owner's Mac had such a call, 2026-12-31; Codex, before the pull
        request)."""
        problems, calls, data = [], self.calls(), read_regular(self.log)
        if data is not None:
            try:
                write_in(out, GUARD_CALLS, data.decode('utf-8', 'replace'))
                self.log.unlink()
            except OSError as error:  # a full disk, say: the job still ends
                problems.append(('unreadable', f'the bridge could not put {GUARD_CALLS} in the '
                                               f'job\'s folder ({error}); until the next agy job '
                                               f'it is {home_path(self.log)}'))
        if calls is None:
            return {'guard_calls': None}, [*problems, (
                'guard-changed', 'the log of its guard hook is gone or could not be read, so '
                                 'whether the guard judged its calls is not known')]
        asked = collections.defaultdict(dict)  # by conversation: each number's calls and answers
        for call, said in calls:
            asked[call.get('conversation')].setdefault(call.get('step'), []).append((call, said))
        never, gaps, cancelled = [], 0, 0
        for record in records:
            judged = asked[record['conversation']]
            unasked = [call for call in record['calls']
                       if not self.allowed(call, judged.get(call['step'], []), ended, done)]
            never += [call['command'] or call['tool'] for call in unasked]
            cancelled += sum(call['ended'] == 'canceled' for call in unasked)
            told = seen.get(record['conversation'], {})
            open_calls = set() if done else {
                call['step'] for call in record['calls'] if call['ended'] == 'unfinished'
                and not told.get(call['step'])} - record['expected']
            gaps += len({*record['expected'], *told, *judged} - record['steps'] - open_calls)
        if never:
            problems.append(('guard-changed', f'agy made {len(never)} '
                             f'call{"s" if len(never) > 1 else ""} its guard never allowed '
                             f'({first_line(str(never[0]))[:120]}), as it does when its hook fails'
                             + (f'; agy says it cancelled {cancelled} of these, so whether '
                                f'{"they" if cancelled > 1 else "it"} ran is not known'
                                if cancelled else '') +
                             f' ({GUARD_CALLS} has every call the guard judged)'))
        if gaps and ended:
            problems.append(('guard-changed', f'{gaps} step{"s" if gaps > 1 else ""} of the job '
                             f'{"are" if gaps > 1 else "is"} missing from agy\'s own record of it, '
                             'so whether the guard judged every call is not known'))
        lost = sum(said is None for _call, said in calls)
        if lost and ended:
            problems.append(('guard-changed', f'its guard hook gave no answer about {lost} '
                             f'call{"s" if lost > 1 else ""}, which agy then runs unguarded '
                             f'({GUARD_CALLS} names each)'))
        return ({'guard_calls': {'asked': len(calls),
                                 'refused': sum(said == 'deny' for _call, said in calls)}},
                problems)

    @staticmethod
    def allowed(call, asked, ended, done):
        """Whether the guard was asked about a call in agy's record (asked:
        what its log has under that number) and, when it ran, let it. One
        agy's record says was refused must have been asked about too: those
        words could be a command's own. One without a result was cut short
        by the job's end, before the hook was asked in a job that was
        stopped (ended). One agy cancelled must have been asked about in a
        job that did all it was asked (done), since nothing shows that it
        never ran; where the run ended over another call, agy cancels what
        it had not begun, and such a job's work is never committed (Copilot
        and cubic, on #178)."""
        same = [said for one, said in asked if one.get('tool') == call['tool']
                and call['command'] in (None, one.get('command'))]
        if len(same) != len(asked):
            return False
        if call['ended'] == 'ran':
            return set(same) == {'allow'}
        return (bool(same) or (call['ended'] == 'unfinished' and not ended)
                or (call['ended'] == 'canceled' and not done))


def agy_preflight(args, checkout):
    """Everything an agy job needs, checked before anything is made:
    signed in (asked without starting a sign-in), the model offered, and
    its quota group with some of every limit left. agy_job() asks the guard
    to refuse CANARY once the job has its hook (AgyHook)."""
    groups = agy_usage()
    models = agy_models()
    slug, level = choose_agy_model(args, models)
    group = agy_group(groups, models[slug])
    if group is None:
        raise Stop(f'agy\'s usage lists no limit for {models[slug]}, so whether it has quota left '
                   'is unknown')
    problem = agy_quota_problem(group)
    if problem:
        raise Stop(problem)
    return slug, level, models[slug]


def agy_settings(checkout, write, tools, sites):
    """agy's settings for this session alone (--settings; never saved):
    commands in the terminal sandbox without asking, never AI credits, no
    MCP tools but the ones the brief names (tools, AgyTools), no browser
    pages opened or files downloaded, the job's websites readable (which
    opens them to its commands too), and no writes where the bridge keeps
    its own files, the guard its hook runs among them, or the owner's agents
    theirs (AGENT_HOMES), nor in the folder in a read-only job (proven
    2026-12-07: the sandbox then refuses them), or in a write job in the
    folders of it that hold what runs outside any sandbox (HOOK_FILES),
    whole, so none can be moved aside and made anew. Anywhere else outside
    its folder agy asks first, which nobody answers in a job, unless the
    owner let it work outside its folders: that is off here.
    A read-only job names agy's Default mode with an empty agentMode (a
    missing one means Auto since agy 1.5.4) and a write job accept-edits,
    never Auto, which would let it judge commands outside the sandbox for
    itself."""
    allow, deny = tools.rules()
    kept = [os.path.expanduser(place) for place in (CACHE, *AGENT_HOMES)]
    kept += [checkout / name for name in HOOK_FOLDERS] if write else [checkout]
    deny += ['execute_url(*)', 'download_url(*)', *(f'write_file({place})' for place in kept)]
    return {'agentMode': 'accept-edits' if write else '', 'toolPermission': 'proceed-in-sandbox',
            'enableTerminalSandbox': True, 'useG1Credits': False,
            'allowNonWorkspaceAccess': False,
            'permissions': {'allow': [*(f'read_url({site})' for site in sites), *allow], 'ask': [],
                            'deny': deny}}


# How agy says its guard hook refused a call (agy 1.6.6). The words after it
# are the guard's; a permission's refusal names the tool, whatever its name.
AGY_HOOK_REFUSED = 'denied by pre-tool hook'
# And that its permissions refused an MCP tool. A service can say something
# of a permission too, of a tool the job may use.
AGY_RULE_REFUSED = 'permission check failed for mcp'


def count_agy_call(tools, args, error, state):
    """Count one MCP tool call of agy's in tools, under server/tool: whether
    it ran, was refused by a permission, failed, or was cancelled when the
    run ended over another."""
    args = args if isinstance(args, dict) else {}
    ended = ('canceled' if state == 'CANCELED' else 'ran' if state == 'DONE' and not error
             else 'refused' if AGY_RULE_REFUSED in error else 'failed')
    calls = tools.setdefault(f'{args.get("ServerName")}/{args.get("ToolName")}',
                             {'ran': 0, 'refused': 0, 'failed': 0, 'canceled': 0})
    calls[ended] += 1


def agy_refusal(name, message):
    """The refusal of a step of agy's by the guard, or by a permission, as
    summary.json's refusals say it, or None. An MCP tool's is the guard's
    alone: what a permission refuses there, count_agy_call counts."""
    refused = (AGY_HOOK_REFUSED in message if name == 'call_mcp_tool' else
               any(word in message.lower() for word in ('denied', 'hook', 'permission')))
    return f'{name}: {message[:400]}' if refused else None


def agy_args(call, whole):
    """The arguments of a call in agy's record of a conversation: as they
    are in the whole one; in the short one each is JSON in a string of its
    own."""
    args = call.get('args') if isinstance(call, dict) else None
    args = args if isinstance(args, dict) else {}
    if whole:
        return args
    said = {}
    for name, value in args.items():
        try:
            said[name] = json.loads(value)
        except (TypeError, ValueError):
            said[name] = value
    return said


def read_agy_stream(path):
    """What agy's stream-json events say: the conversation, the folder and
    permission mode it started with, its model, each tool step by its
    last state, the numbers of all its steps, those the guard or a
    permission refused, each MCP tool it called (count_agy_call), the
    helper agents it started, by their conversations, and its result; and
    its final message (answer), apart from what it said before that between
    its steps (said_before): agy 1.6.6 joins them all in its result."""
    found = {'conversation': None, 'ran_in': None, 'permission_mode': None, 'model': None,
             'steps': {}, 'numbers': {}, 'refusals': {}, 'tools_used': {}, 'helpers': [],
             'result': None}
    said = {}  # each message, by its step's number: agy sends it in pieces
    for line in read_answer(path).splitlines():
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if not isinstance(event, dict):
            continue
        kind = event.get('event')
        if kind == 'init':
            init = event.get('init') if isinstance(event.get('init'), dict) else {}
            found.update(conversation=event.get('conversation_id'), ran_in=init.get('cwd'),
                         permission_mode=init.get('permission_mode'), model=init.get('model'))
        elif kind == 'step_update':
            update = event.get('step_update') if isinstance(event.get('step_update'), dict) else {}
            if type(update.get('step_index')) is int and (
                    update.get('conversation_id') in (None, found['conversation'])):
                number = update['step_index']
                found['numbers'][number] = found['numbers'].get(number, False) or (
                    update.get('step_type') == 'tool' and update.get('state') in ('DONE', 'ERROR'))
            helpers = update.get('subagent_info')
            helpers = helpers.get('subagents') if isinstance(helpers, dict) else None
            found['helpers'] += [helper['conversation_id'] for helper in helpers or []
                                 if isinstance(helper, dict)
                                 and isinstance(helper.get('conversation_id'), str)]
            words = update.get('text_delta')
            if update.get('step_type') == 'agent_response' and isinstance(words, str) and (
                    update.get('conversation_id') in (None, found['conversation'])):
                number = update.get('step_index')
                said[number] = said.get(number, '') + words
            if update.get('step_type') != 'tool' or update.get('state') not in ('DONE', 'ERROR'):
                continue
            info = update.get('tool_info') if isinstance(update.get('tool_info'), dict) else {}
            found['steps'][update.get('step_index')] = (info.get('name'), update.get('state'))
            error = info.get('error') if isinstance(info.get('error'), dict) else {}
            message = str(error.get('message') or '')
            refusal = agy_refusal(info.get('name'), message)
            if refusal:  # by its step: a step can be told of twice, two refused in the same words
                found['refusals'][update.get('step_index')] = refusal
            elif info.get('name') == 'call_mcp_tool':
                # A call cancelled as the run ended says DONE here too, with
                # neither an answer nor an error (agy 1.6.6).
                count_agy_call(found['tools_used'], info.get('parameters'), message,
                               update['state'] if 'output' in info or message else 'CANCELED')
        elif kind == 'result' and isinstance(event.get('result'), dict):
            found['result'] = event['result']
            found['conversation'] = event['result'].get('conversation_id') or found['conversation']
    found['refusals'] = list(found['refusals'].values())
    whole = str((found['result'] or {}).get('response') or '')
    spoken = [number for number, words in said.items() if words.strip()]
    last = said[spoken[-1]] if spoken else ''
    words, answer, before = last.strip(), whole, ''
    if words and whole.rstrip().endswith(words):
        # Its first line can begin with the spaces that make it code; agy's
        # result leaves them out where nothing stands before them, so they
        # are taken from the stream (Codex, before the pull request).
        spaces, at = last[:len(last) - len(last.lstrip())], whole.rfind(words)
        answer, before = spaces + whole[at:], whole[:at].removesuffix(spaces)
        # What it said before its last call only tells what it was about to
        # do: no final message (Codex, before the pull request).
        if type(spoken[-1]) is int and any(
                number > spoken[-1] for number, ended in found['numbers'].items() if ended):
            answer, before = '', whole
    found.update(answer=answer, said_before=before)
    return found


def keep_agy_words(out, stream):
    """Write agy's final message in its job's folder, and beside it what it
    said before that, where there is any. Returns the job's problem when
    they cannot be written, on a full disk, say: the job still ends."""
    try:
        write_in(out, 'result.md', stream['answer'])
        if stream['said_before'].strip():
            write_in(out, 'said-before.md', stream['said_before'])
    except OSError as error:
        return 'unreadable', f'the bridge could not write agy\'s words in its folder ({error})'
    return None


UNFINISHED = 'the job ended before it was finished'  # of a picture a helper was making


def agy_steps(path):
    """The steps of agy's record of a conversation, by their numbers: agy
    counts them from 0 and leaves none out, though it once wrote one after
    those that followed it (agy 1.6.6). One without a number, or a line
    that cannot be read, is none this bridge knows."""
    steps = {}
    for line in read_answer(path).splitlines():
        try:
            step = json.loads(line)
        except ValueError:
            continue
        if isinstance(step, dict) and type(step.get('step_index')) is int:
            steps[step['step_index']] = step
    return steps


def agy_transcript(conversation):
    """agy's own record of the conversation: the models its steps ran on,
    in order, how many steps carry thinking, how many were cancelled, how
    many commands ran outside the terminal sandbox, and the largest context
    one model call held (its new and cached input tokens), so a job cut
    short near a context limit can be told from one that ended early; with
    its path. None when there is none, and when no step in it names a model
    (empty, broken, or in a form this bridge does not know): then nothing
    in it shows how the job ran. A step that calls tools is followed by one
    step for each call's result, numbered on from it in the calls' order
    (each of 948 calls, agy 1.6.6). A command agy asks to run outside the
    sandbox (BypassSandbox) asks for an approval nobody can give in a job,
    so it never runs in the bridge's modes; auto mode runs it without
    asking (2026-12-07), so one that ran means the job did not get the mode
    it was given.

    Also each call it made, of any tool, with how it ended, one it
    cancelled too (calls); the numbers of its steps, and those it should have
    (steps and expected, for AgyHook.judged); each MCP tool it called
    (tools_used); the steps the guard or a permission refused
    (agy_refusal); each picture it made, as (where agy saved it or None,
    why it was not made or None, when); and the helper agents it started,
    by their conversations: agy hands work such as making a picture to a
    helper with a conversation of its own, whose steps its stream leaves
    out (agy 1.6.6)."""
    if not isinstance(conversation, str) or not AGY_ID.match(conversation):
        return None
    kept = Path(os.path.expanduser(AGY_BRAIN)) / conversation / '.system_generated'
    # agy keeps it twice (1.6.6): whole, and with every long text cut.
    paths = [path for path in (kept / 'logs/transcript_full.jsonl', kept / 'logs/transcript.jsonl')
             if path.is_file()]
    if not paths:
        return None
    path, whole = paths[0], paths[0].name == 'transcript_full.jsonl'
    steps, calls = agy_steps(path), {}  # each call, by the number of its result
    found = {'path': home_path(path), 'conversation': conversation, 'models': [],
             'thinking_steps': 0, 'canceled_steps': 0,
             'unsandboxed': 0, 'largest_context': 0, 'calls': [], 'tools_used': {},
             'refusals': [], 'pictures': [],
             'helpers': sorted(helper.stem for helper in kept.glob('subagents/*.json'))}
    when = ''  # the time of the step read last that has one
    for number, step in sorted(steps.items()):
        if isinstance(step.get('model'), str) and step['model'] not in found['models']:
            found['models'].append(step['model'])
        when = str(step.get('created_at') or when)
        if step.get('thinking'):
            found['thinking_steps'] += 1
        if step.get('status') == 'CANCELED':
            found['canceled_steps'] += 1
        if step.get('type') == 'PLANNER_RESPONSE':
            held = sum(step.get(key) for key in ('input_tokens', 'cache_read_tokens')
                       if isinstance(step.get(key), int))
            found['largest_context'] = max(found['largest_context'], held)
            made = step.get('tool_calls') if isinstance(step.get('tool_calls'), list) else []
            calls.update((number + place, {
                'step': number + place, 'tool': call.get('name') if isinstance(call, dict) else None,
                'args': agy_args(call, whole), 'when': when, 'ended': 'unfinished'})
                for place, call in enumerate(made, 1))
        elif number in calls:
            call, error = calls[number], str(step.get('error') or '')
            name, args = call['tool'], call['args']
            call['ended'] = ('canceled' if step.get('status') == 'CANCELED'
                             else 'refused' if AGY_HOOK_REFUSED in error else 'ran')
            if str(args.get('BypassSandbox')).lower() == 'true' and step.get('status') == 'DONE':
                found['unsandboxed'] += 1
            refusal = agy_refusal(name, error)
            if refusal:
                found['refusals'].append(refusal)
            elif name == 'call_mcp_tool':
                count_agy_call(found['tools_used'], args, error, step.get('status'))
            if name == 'generate_image':
                media = step.get('media') if isinstance(step.get('media'), list) else []
                places = [str(one.get('uri')) for one in media if isinstance(one, dict)]
                found['pictures'] += [
                    (urllib.parse.unquote(place.removeprefix('file://')), None, when)
                    for place in places] or [(None, first_line(error) or 'agy says no more', when)]
    found['pictures'] += [(None, UNFINISHED, call['when']) for call in calls.values()
                          if call['tool'] == 'generate_image' and call['ended'] == 'unfinished']
    # A command agy cut in the short record is not known word for word.
    found['calls'] = [{'step': call['step'], 'tool': call['tool'], 'ended': call['ended'],
                       'command': call['args'].get('CommandLine') if whole else None}
                      for call in calls.values()]
    found['steps'] = {*steps}
    found['expected'] = {*range(max(steps, default=-1) + 1),
                         *(number for other in paths[1:] for number in agy_steps(other))}
    return found if found['models'] else None


def agy_helpers(started, transcript):
    """agy_transcript of every helper agent of a job, and of theirs, from
    the conversations its stream says it started, those its guard was asked
    about (AgyHook.others) and those its transcript keeps; None for one
    whose transcript cannot be read."""
    waiting, found = [*started, *(transcript['helpers'] if transcript else [])], {}
    while waiting:
        conversation = waiting.pop(0)
        if conversation not in found:
            found[conversation] = agy_transcript(conversation)
            waiting += (found[conversation] or {}).get('helpers', [])
    return list(found.values())


def agy_failure(words):
    """The outcome agy's own words about a failure point to."""
    low = words.lower()
    if any(word in low for word in ('sign in', 'signed in', 'authenticat', 'login')):
        return 'not-signed-in'
    if any(word in low for word in ('quota', 'resource_exhausted', 'resource exhausted',
                                    'rate limit', 'usage limit', 'limit reached')):
        return 'quota-exhausted'
    if any(word in low for word in ('timeout', 'timed out', 'deadline')):
        return 'timed-out'
    return 'failed'


def agy_outcome(checkout, slug, level, tools, stream, transcript, helpers, stderr, code):
    """summary.json's fields from agy's own records (its stream, its
    transcript and its helper agents'), and the problems they show, as
    (outcome, words) pairs."""
    result = stream['result'] or {}
    usage = result.get('usage') if isinstance(result.get('usage'), dict) else {}
    thinking = usage.get('thinking_tokens') or 0
    denied = result.get('denied_actions') or []
    used, read = stream['tools_used'], [record for record in (transcript, *helpers) if record]
    refusals = stream['refusals']
    for record in read[1 if transcript else 0:]:  # the stream has the main conversation's own
        refusals = [*refusals, *record['refusals']]
        for tool, calls in record['tools_used'].items():
            before = used.setdefault(tool, dict.fromkeys(calls, 0))
            used[tool] = {ended: before[ended] + count for ended, count in calls.items()}
    bypassed, lost = sum(record['unsandboxed'] for record in read), helpers.count(None)
    extra = {'model_asked': slug, 'effort_asked': level, 'model_started': stream['model'],
             'models_ran': transcript['models'] if transcript else None,
             'thinking_tokens': thinking,
             'thinking_steps': transcript['thinking_steps'] if transcript else None,
             'unsandboxed_commands': bypassed if transcript and not lost else None,
             'largest_context': transcript['largest_context'] if transcript else None,
             'plugins': tools.plugins, 'mcp_servers': list(tools.servers),
             'tools_allowed': tools.names(), 'tools_used': used,
             # A helper's model is agy's own choice, not the job's.
             'helpers': [record['models'] if record else 'its transcript was not found'
                         for record in helpers],
             'conversation': stream['conversation'],
             'transcript': transcript['path'] if transcript else None,
             'usage': usage or None, 'agy_status': result.get('status'),
             'agy_error': result.get('error'), 'finished_reason': result.get('finished_reason'),
             'denied_actions': denied, 'ran_in': stream['ran_in'],
             'permission_mode': stream['permission_mode'], 'tool_steps': len(stream['steps']),
             'refusals': refusals}
    problems = []
    if stream['ran_in'] and Path(stream['ran_in']).resolve() != checkout:
        problems.append(('wrong-folder', f'ran in the wrong folder ({stream["ran_in"]})'))
    if stream['permission_mode'] != 'proceed-in-sandbox':
        problems.append(('unsafe-settings', f'agy started with permission mode '
                                            f'{stream["permission_mode"]}, not proceed-in-sandbox'))
    if bypassed:
        problems.append(('unsafe-settings', f'agy ran {bypassed} '
                                            f'command{"s" if bypassed > 1 else ""} '
                                            'outside its terminal sandbox without asking, which '
                                            'its mode for this job never allows'))
    ended_well = code == 0 and result.get('status') == 'SUCCESS'
    if not ended_well:
        # A run that did not end well is the problem; what it then left out
        # (an answer, a model, thinking) is not another.
        why = (first_line(str(result.get('error') or '')) or first_line(stderr)
               or 'no reason given')
        kind = agy_failure(' '.join(str(part) for part in (
            result.get('error'), result.get('finished_reason'), stderr[-2000:]) if part))
        if stream['result'] is None and code == 0:
            problems.append(('failed', 'agy printed no result'))
        elif kind != 'failed' or code == 0:  # finish() says a failed exit itself
            problems.append((kind, f'agy ended with status {result.get("status")}: {why}'))
    if denied:
        problems.append(('ended-by-permission', f'agy asked for a permission nobody can give in a '
                                                f'job, so it ended there ({len(denied)} denied: '
                                                'denied_actions lists them)'))
    ran = [tool for tool, calls in used.items() if calls['ran']
           and not tools.may(*tool.partition('/')[::2])]
    if ran:
        problems.append(('connectors-on', f'agy ran MCP tools the job turned off '
                                          f'({", ".join(ran[:8])})'))
    refused = [tool for tool, calls in used.items() if calls['refused']]
    if refused:
        problems.append(('tool-refused', 'agy refused the job tools the brief does not let it use '
                         f'({", ".join(refused[:8])}). Name the ones it needs in "tools:", with '
                         'their plugin or server, and hand the job off again; one whose work '
                         'leaves the Mac and cannot be undone is the owner\'s to allow'))
    if ended_well:
        if not stream['answer'].strip():
            problems.append(('empty-answer', 'agy ended without a final message' + (
                ': it said nothing after its last step (said-before.md has what it said before)'
                if stream['said_before'].strip() else '')))
        # Work agy committed itself waits on this too: nothing says the
        # guard judged each call (AgyHook.judged) where agy's record of the
        # conversation is not there (Codex, before the pull request).
        if lost:
            problems.append(('guard-changed', f'the transcript of {lost} helper '
                             f'agent{"s" if lost > 1 else ""} was not found, so what ran there, '
                             'and whether in the sandbox and with the guard\'s leave, is not '
                             'known'))
        orchestrator = level is None and slug.startswith('gemini-pro-orchestrator')
        if transcript is None:
            problems.append(('guard-changed', 'agy\'s transcript of the conversation was not '
                                              'found, so which model ran, and whether the guard '
                                              'judged every call, is not known'))
        elif orchestrator and not transcript['models']:
            problems.append(('model-not-confirmed', 'agy\'s transcript names no model'))
        elif not orchestrator and (transcript['models'] != [slug] or stream['model'] != slug):
            problems.append(('model-not-confirmed', f'agy\'s records say {stream["model"]} started '
                                                    f'and {", ".join(transcript["models"]) or "no model"}'
                                                    f' ran, not {slug} alone'))
        if slug.startswith('gemini') and not thinking and not (
                transcript and transcript['thinking_steps']):
            problems.append(('no-thinking', f'{slug} used no thinking tokens'))
    if refusals:
        problems.append(('refused', f'the guard or a permission refused {len(refusals)} '
                                    'of agy\'s steps (refusals lists them)'))
    return extra, problems


def agy_commits_checked(checkout, out, start):
    """For an agy write job: the privacy check beside the bridge on every
    commit the job left on its branch, agy's own (if its sandbox ever lets
    it commit) and the bridge's (their files, messages, authors and
    committers), in privacy-check-branch.txt. Returns summary.json's note,
    a problem or None, and the full tip commit when it could be read."""
    try:
        head = git(checkout, 'rev-parse', 'HEAD')
    except Stop as error:
        return ('not checked',
                ('privacy-check', f'the bridge could not read agy\'s commits ({error})'), None)
    if not start or head == start:
        return 'no commits', None, head
    report, code = privacy_check(checkout, '', f'{start}..{head}')
    try:
        write_in(out, 'privacy-check-branch.txt', report)
    except OSError as error:  # a full disk: what the check found is nowhere a reader can see
        return 'not kept', ('privacy-check', f'the bridge could not keep the privacy check\'s '
                                             f'report on agy\'s commits ({error}): never push '
                                             'them until the check has run on them again'), head
    if code == 0:
        return 'passed', None, head
    if code == 1:
        return ('failed', ('privacy-check', 'the privacy check found personal details in agy\'s '
                                             'commits, or failed (privacy-check-branch.txt says '
                                             'which): never push them as they are'), head)
    return ('not run', ('privacy-check', 'the privacy check could not run on agy\'s commits, or has '
                                          'no private list (privacy-check-branch.txt says why)'), head)


def agy_job(args):
    brief_settings(args)
    # Held before its state is read or its guard hook written (only whether
    # it is agy's clone is asked of git first): a running job's agent may
    # change them, and the bridge puts them back after that job
    # (CodeRabbit, on #140).
    checkout = hold_agy_folder()
    slug, level, display = agy_preflight(args, checkout)
    tools = agy_tools(args)
    plugins_before = agy_plugins_kept(checkout)
    # Read while the folder is held, so a project an earlier job made is
    # seen (CodeRabbit, on #140).
    project = agy_project(checkout)
    require_clean(checkout)  # the folder is shared by every agy job
    branch = f'antigravity/{args.branch}' if args.write else None
    refresh_agy_folder(checkout)
    code = keep_guard_code(checkout)
    _cache, cache_problem = clear_guard_caches(checkout)
    if cache_problem:
        raise Stop(cache_problem)
    # agy's folder is a clone of its own: what it fetched moved nothing in
    # the owner's, which the guard is taken from (Codex, before the pull
    # request).
    clone = owner_clone()
    git(clone, *FETCH_MAIN, stoppable=True)
    try:
        guard = AgyHook(checkout, clone, main_commit(clone))
    except OSError as error:
        raise Stop(f'agy\'s guard hook could not be made ({error})') from error
    hooks = hook_snapshot(checkout)
    kind = 'write' if args.write else 'read'
    # Until agy starts, a step that fails takes back what was made for the
    # job: its folder, and a write job's branch, with agy's folder back at
    # the origin/main it was refreshed to (CodeRabbit, on #140).
    with SetUp() as setup:
        setup.made(guard.undo)
        guard.start()
        if branch:
            start = git(checkout, 'rev-parse', 'HEAD')
            start_agy_branch(checkout, branch)
            setup.made(functools.partial(undo_branch, checkout, ['--detach', start], branch))
        out = make_job_folder(checkout, 'agy', kind)
        setup.made(functools.partial(drop_job_folder, out))
        try:  # kept now, to tell whether it changes while the job runs
            privacy_kept = PRIVACY_CHECK.read_bytes()
        except OSError:
            privacy_kept = None
        setup.made(functools.partial(put_back_agy_plugins, checkout, plugins_before))
        hide_agy_plugins(checkout, tools, plugins_before)
        prompt = brief_text(args, checkout, branch, place=agy_place(args, tools))
        write_in(out, 'brief.md', prompt)
        settings = agy_settings(checkout, args.write, tools, args.sites)
        seconds = int(args.timeout * 60)  # at least 60: parse_args refuses less
        command = ['agy', '-p', prompt,
                   *(['--project', project] if project else ['--new-project']),
                   '--model', slug, '--settings', json.dumps(settings, separators=(',', ':')),
                   '--output-format', 'stream-json', '--print-timeout', f'{seconds}s']
        write_command(out, [part if part != prompt else '<brief.md>' for part in command],
                      checkout)
        before = git_state(checkout)
        start_output(out)
        announce_job(out, 'agy', kind)
    # A stop is noted (note_stop), never fatal, until done is written, so
    # the put-backs below always run.
    try:
        result = run(command, checkout, out, seconds / 60 + 1, None, JOB_UNTOLD)
        stream = read_agy_stream(out / 'output.txt')
        words_problem = keep_agy_words(out, stream)
    finally:  # an error in reading agy's output never skips these
        try:
            guard_hook, guard_problems = guard.end()
        finally:
            try:
                guard_code, code_problem, _put_back = restore_guard_code(checkout, code,
                                                                         before['head'])
            finally:
                try:
                    guard_cache, cache_problem = clear_guard_caches(checkout)
                finally:
                    plugins_problem = None
                    try:
                        put_back_agy_plugins(checkout, plugins_before)
                    except Stop as error:
                        plugins_problem = str(error)
    started = result[2] != 'not-started'  # one that never started left nothing to read
    transcript = agy_transcript(stream['conversation'])
    helpers = agy_helpers([*stream['helpers'], *guard.others(stream['conversation'])], transcript)
    extra, problems = (agy_outcome(checkout, slug, level, tools, stream, transcript, helpers,
                                   read_answer(out / 'stderr.txt'), result[0])
                       if started else ({}, []))
    ended = stream['result'] or {}
    done = (result[0] == 0 and ended.get('status') == 'SUCCESS'
            and not ended.get('denied_actions'))
    judged, unjudged = guard.judged(out, [record for record in (transcript, *helpers) if record],
                                    {stream['conversation']: stream['numbers']},
                                    ended=result[0] is not None, done=done)
    problems.append(words_problem)
    problems.append(undone_problem(extra, stream['answer'], 0 if done else 1))
    if IMAGES in args.tools:
        problems.append(pictures_kept(out, extra, AGY_BRAIN, [
            picture for record in (transcript, *helpers) if record
            for picture in record['pictures']]))
    extra = {'agent': 'agy', 'kind': kind,
             'read_only': not args.write, 'model_name': display, 'settings': settings,
             'sites': args.sites,
             **extra, 'guard_copy': guard.commit, 'guard_hook': guard_hook, **judged,
             'guard_code': guard_code, 'guard_cache': guard_cache}
    problems += [*(('guard-changed', problem) for problem in guard_problems), *unjudged,
                 *(('guard-changed', problem) for problem in (code_problem, cache_problem) if problem)]
    problems.append(('unsafe-settings', plugins_problem) if plugins_problem else None)
    problems.append(left_running(out))
    try:
        extra['project'] = agy_project(checkout)
        if extra['project'] is None and started:
            problems.append(('unsafe-settings', 'agy made no project for its folder'))
    except Stop as error:
        extra['project'] = None
        problems.append(('unsafe-settings', str(error)))
    try:
        problems.append(hook_changes(checkout, hooks, args.write, before['head']))
    except Stop as error:
        problems.append(('unreadable', f'the bridge could not read what the job changed '
                                       f'({error})'))
    if args.write:
        # The bridge commits what agy left, then checks every commit on
        # the branch, agy's own included. Only when agy's transcript was
        # read and the job ended with nothing held_work() refuses: never
        # after a job that changed the guard's code (the folder keeps
        # the put-back as a change, so the next job is refused until a
        # thread has read it), ran a command outside its sandbox, or
        # stopped at an approval part way.
        held = (held_work(problems, confirmed=extra.get('unsandboxed_commands') is not None)
                if started else 'not committed: agy never started')
        if held:
            extra['bridge_commit'] = held
        else:
            extra['bridge_commit'], problem = commit_work(
                checkout, out, branch, stream['answer'], result, privacy_kept, agent='agy')
            if problem:
                problems.append(('stopped' if problem.startswith('stopped')
                                 else 'not-committed', problem))
        extra['privacy_check'], problem, tip = agy_commits_checked(checkout, out, before['head'])
        problems.append(problem)
        extra['integration'] = {'source': AGY_FOLDER, 'branch': branch,
                                'start': before['head'], 'tip': tip}
        extra['review'] = f'python3 -I scripts/agent-bridge.py review {out.name}'
    return out, finish(out, checkout, before, result, extra, problems)


# status, jobs, result, wait --------------------------------------------------


def status(_args):
    """What a thread needs to know before handing a job off, each line
    checked now. Prints as it goes; a check that fails says why and the
    rest still run."""
    def show(label, check):
        # A stop is noted (note_stop), as in a job: a question under way
        # ends at once with all it started (child_run's Stopped), and
        # status ends there, with no line for it. Raised where it landed, a
        # stop could come as a question had just been started and leave it
        # running (Codex, on #142).
        try:
            text = check()
        except Stop as error:
            text = f'NOT READY: {error}'
        if STOPS:  # noted during the check, which then ended at once: never a NOT READY line
            raise StatusStopped()
        # An output nobody reads any more (a hangup closes the terminal)
        # takes the line and ends nothing in a Python error (say); a stop
        # noted as it is printed still ends status stopped (CodeRabbit, on
        # #142).
        say(f'{label}: {text}')
        if STOPS:
            raise StatusStopped()

    def version(tool):
        said = run_quiet([tool, '--version'])
        return first_line(said.stdout) or first_line(said.stderr)

    try:
        here = brickson_checkout(os.getcwd())
    except Stop:
        here = None

    source = {}

    def guard_source():
        """The owner's clone and the commit its origin/main names, fetched
        once for every line that asks, within STATUS_FETCH_SECONDS, so
        status brings the clean copies up to date; a fetch that fails or
        runs out of time is said, and the copies are made from main as
        last fetched there, so status works offline. A Stop when no copy
        can be taken, the same for every line."""
        if 'stop' in source:
            raise Stop(source['stop'])
        if 'commit' not in source:
            try:
                clone = owner_clone()
                try:
                    git(clone, *FETCH_MAIN, stoppable=True,
                        timeout=STATUS_FETCH_SECONDS)
                    source['fetched'] = 'fetched just now'
                except Stopped:
                    raise
                except Stop as error:
                    source['fetched'] = ('as last fetched there: it could not be fetched now '
                                         f'({error})')
                source['clone'], source['commit'] = clone, main_commit(clone)
            except Stop as error:
                source['stop'] = str(error)
                raise
        return source['clone'], source['commit']

    def guard_copies():
        clone, commit = guard_source()
        return (f'taken from origin/main in {home_path(clone)} at {commit[:12]}, '
                f'{source["fetched"]}')

    def codex_models_line():
        models = codex_models()
        return '; '.join(f'{slug} ({", ".join(codex_levels(entry))}; default '
                         f'{entry.get("default_reasoning_level")})'
                         for slug, entry in sorted(models.items()) if entry.get('visibility') == 'list')

    def copy_made_again(left):
        """'' when the clean copy that the registration an earlier job left
        names is there as the guard's adapter looks for it (copy_named, in
        scripts/agent-hooks/); without it the adapter refuses every Codex
        call in the checkout, so it is made again from origin/main's commit
        it names in the owner's clone, the registration, which keeps the
        checkout's own guard code from running, staying as it is, and that
        is said; a Stop, with what to do, when it cannot be (CodeRabbit, on
        #146)."""
        copy = guard_home() / 'copies' / left
        if re.fullmatch(r'[0-9a-f]{40}|[0-9a-f]{64}', left) is None:
            problem = 'its registration names no commit'
        elif all((copy / name).is_file() for name in GUARD_CODE):
            return ''
        else:
            try:
                clean_guard(guard_source()[0], left)
                return ', whose copy was not all there and is made again now'
            except Stopped:
                raise
            except (Stop, OSError) as error:
                problem = f'its copy is not all there and could not be made again ({error})'
        raise Stop(f'an earlier job left Codex here running the clean copy of the guard from '
                   f'{left[:12]}, but {problem}, so every command a Codex session runs here is '
                   'refused; the next Codex job here makes a copy and registers it in its place')

    def codex_guard():
        problem = codex_home_problem()
        if problem:
            raise Stop(problem)
        adapter = codex_guard_adapter()
        if adapter is None:
            raise Stop('not in ~/.codex/hooks.json')
        if here is None:
            return (f'{home_path(adapter)} (its canary is asked only when status runs in a '
                    'Brickson worktree)')
        # Held, not waited for: a job that holds the checkout has its own
        # clean copy registered there, which status must not take away.
        try:
            hold_checkout(here)
        except Busy:
            return ('not checked now: a bridge job is using this checkout; the next job checks '
                    'it before it starts')
        left = registered_commit(here)
        if left:
            remade = copy_made_again(left)
            return (f'{home_path(adapter)}; an earlier job left Codex here running the clean copy '
                    f'of the guard from {left[:12]}{remade} (its summary\'s guard_registration '
                    'says why); Codex jobs here keep it, so remove it by hand (`rm '
                    f'{home_path(guard_registration(here))}`) once nothing such a job started '
                    'still runs and a thread has read any change to the guard\'s code here, '
                    'and the caches beside it')
        # The guard is asked through a clean copy of origin/main's,
        # registered for the moment it is asked: never the checkout's own
        # guard code, which a job may have changed, run outside any sandbox.
        clone, commit = guard_source()
        try:
            guard, _blobs = clean_guard(clone, commit)
            register_guard(here, commit)
        except OSError as error:
            raise Stop(f'the clean copy of the guard could not be made ({error})') from error
        try:
            codex_hook_runs_copy(here, guard)
            elsewhere = codex_hook_ignores_call_folder(here, guard)
            problem = guard_refuses(codex_hook_command(adapter), 'codex', here) or elsewhere
            if problem:
                raise Stop(problem)
        finally:
            unregister_guard(here)
        asked = (f'{home_path(adapter)}; refuses `{CANARY}` when asked, through a clean copy of '
                 f'the guard from origin/main at {commit[:12]}')
        seen = codex_hook_seen()
        if seen and seen.get('settings') == codex_hook_settings(here):
            return (f'{asked}; Codex was seen refusing it {seen.get("checked")}, with its hook '
                    'settings as they are now in this checkout')
        return (f'{asked}; Codex\'s hook settings here changed since Codex was last seen refusing '
                'it, or it never was: the next Codex job checks first, with one small model call')

    def outside_guard():
        """The clean copy that Codex sessions started outside every
        Brickson checkout run for each call whose folder, as Codex gives
        it, is one: made again from
        origin/main in the owner's clone (guard_source), so one that went
        is there again, and noted, whatever adapter is installed and
        whatever folder status runs in, so it is there before the adapter
        that uses it is; then the installed adapter is asked, from a folder
        outside every checkout, which guard such a call into the owner's
        clone gets, so a copy the adapter would not run is never reported
        as working (Codex, on this pull request before it opened)."""
        clone, commit = guard_source()
        try:
            guard, _blobs = clean_guard(clone, commit)
            record_outside_guard(commit)
        except OSError as error:
            raise Stop(f'the clean copy of the guard could not be made ({error})') from error
        # Asked from a folder outside every checkout, as such a session
        # would run it.
        adapter = codex_hook_adapter()
        place = Path(tempfile.mkdtemp(prefix='agent-bridge-outside-'))
        try:
            said = adapter_guard(adapter, place, clone)
        except Stop:
            said = None
        finally:
            shutil.rmtree(place, ignore_errors=True)
        if said is None or os.path.realpath(said) != os.path.realpath(guard):
            raise Stop(f'the bridge keeps the clean copy of the guard from origin/main at '
                       f'{commit[:12]} for them, but the installed Codex adapter does not use it '
                       f'yet: {INSTALL_ADAPTER}')
        # Only a command whose folder, as Codex gives it, is a checkout:
        # one that moves into a checkout itself is not checked (Codex's
        # sixth review of this pull request; docs/HANDOFF.md, *Next steps,
        # in order*).
        return ('commands Codex runs with a Brickson checkout as their folder run the clean '
                f'copy of the guard from origin/main at {commit[:12]} (one that moves into a '
                'checkout itself is not checked)')

    def agy_quota():
        lines = []
        for group in agy_usage():
            limits = ', '.join(
                f'{bucket.get("window")} {round(100 * bucket.get("remaining_fraction", 0))}% left'
                + (f' (resets {bucket.get("reset_time")})'
                   if not str(bucket.get('reset_time', '')).startswith('1970') else '')
                for bucket in group.get('buckets') or [] if isinstance(bucket, dict))
            lines.append(f'{group.get("name")}: {limits}')
        return 'signed in; ' + '; '.join(lines)

    agy_hold = {}

    def agy_held():
        """agy's clone, held by status for the rest of its run, or None
        while a job or another `status` holds it; tried once
        (hold_agy_folder). Held before the folder's state or its guard
        hook's files are read: a running job's agent may change them, and
        the bridge commits or puts them back after that job (CodeRabbit and
        cubic, on #140). A folder that is not agy's clone, or is missing, is
        a problem, never a running job, and its guard is never run."""
        if 'result' not in agy_hold:
            try:
                agy_hold['result'] = hold_agy_folder()
            except Busy:
                agy_hold['result'] = None
            except Stop as error:
                agy_hold['result'] = error
        if isinstance(agy_hold['result'], Stop):
            raise agy_hold['result']
        return agy_hold['result']

    def agy_folder():
        checkout = agy_held()
        if checkout is None:
            return (f'{AGY_FOLDER}, a job or another `status` is using it: not read now, since '
                    'what a job has changed there is its own until it ends')
        changed = changed_files(checkout)
        head = git(checkout, 'rev-parse', '--short', 'HEAD')
        where = git(checkout, 'branch', '--show-current', check=False) or f'detached at {head}'
        return (f'{AGY_FOLDER}, {where}, '
                + (f'{len(changed)} uncommitted changes (the next job is refused until a thread '
                   'deals with them)' if changed else 'clean'))

    def agy_guard():
        # Held, so it never takes a running job's hook away.
        checkout = agy_held()
        if checkout is None:
            return ('not checked now: a job or another `status` is using the folder; the next '
                    'job checks it before it starts')
        clone, commit = guard_source()
        try:
            hook = AgyHook(checkout, clone, commit)
        except OSError as error:
            raise Stop(f'it could not be made ({error})') from error
        problem = hook.refuses()
        if problem:
            raise Stop(problem)
        return (f'in place; refuses `{CANARY}` when asked, through a clean copy of the guard from '
                f'origin/main at {commit[:12]}')

    def agy_project_line():
        project = agy_project(Path(os.path.expanduser(AGY_FOLDER)).resolve())
        return project or 'none yet (the first job makes it, with no permission grants)'

    show('codex', lambda: version('codex'))
    show('codex sign-in', lambda: codex_signed_in() or 'signed in')

    def codex_quota():
        limits = codex_limits()
        if limits is None:
            return 'not known: no Codex session on this Mac has recorded its limits yet'
        when, limits = limits
        problem = codex_quota_problem(limits, time.time())
        if problem:
            raise Stop(problem)
        used = '; '.join(f'{round(window.get("used_percent") or 0)}% of the {name} limit used'
                         + (f' (resets {utc_text(window["resets_at"])})'
                            if isinstance(window.get('resets_at'), (int, float)) else '')
                         for name, window in codex_windows(limits))
        return f'{used or "no limit recorded"}, as of the newest Codex session ({when})'

    show('codex quota', codex_quota)
    show('codex models', codex_models_line)

    def codex_plugins_line():
        with CodexServer(here, [*codex_features_off(), '--enable', 'plugins']) as server:
            installed = codex_installed(server)
        names = [shown for _on, shown, _where in installed.values()]
        return ', '.join(sorted(shown if plain_name(shown) == name.split('@')[0]
                                and names.count(shown) == 1 else f'{shown} ({name})'
                                for name, (_on, shown, _where) in installed.items())) or 'none'

    def agy_plugins_line():
        # With what each brings, as a brief names it: agy says nothing else of it.
        return ', '.join(name + (f' ({", ".join(brings)})' if brings else '')
                         + ('' if on else ' [switched off]')
                         for name, (on, brings) in sorted(agy_plugins().items())) or 'none'

    show('codex plugins (off in every job unless its brief names them)', codex_plugins_line)
    show('codex MCP servers (off in every job unless its brief names them)',
         lambda: ', '.join(codex_servers(argparse.Namespace(mcp=[]), here)) or 'none')
    show('clean copies of the guard', guard_copies)
    show('codex guard hook', codex_guard)
    show('codex sessions started elsewhere', outside_guard)
    show('agy', lambda: version('agy'))
    show('agy sign-in and quota', agy_quota)
    show('agy models', lambda: ', '.join(agy_models()))
    show('agy plugins, each with its MCP servers (hidden in every job unless its brief names them)',
         agy_plugins_line)
    show('agy MCP servers the owner added (denied in every job unless its brief names them)',
         lambda: ', '.join(agy_own_servers()) or 'none')
    show('agy folder', agy_folder)
    show('agy guard hook', agy_guard)
    show('agy project', agy_project_line)
    say('recent jobs:' + (''.join(f'\n  {line}' for line in recent_jobs()) or ' none'))
    if STOPS:  # noted after the last check: a stopped status never ends as if it had not been
        raise StatusStopped()
    return 0


def job_entries():
    """The jobs the bridge has started (CACHE/jobs.jsonl), oldest first."""
    try:
        lines = (Path(os.path.expanduser(CACHE)) / 'jobs.jsonl').read_text().splitlines()
    except OSError:
        return []
    entries = []
    for line in lines:
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if isinstance(entry, dict) and isinstance(entry.get('folder'), str):
            entries.append(entry)
    return entries


def alive(pid):
    try:
        os.kill(int(pid), 0)
    except (ProcessLookupError, ValueError, TypeError):
        return False
    except PermissionError:
        return True
    return True


def ended_files(folder):
    """The summary.json and result.md the bridge wrote when the job ended,
    each read once, as (summary, result) bytes (result None if there was
    none), or None unless both match the bridge's own record of that end
    (end_record): a later job's agent can write in an earlier job's folder
    in the same checkout."""
    try:
        record = json.loads(end_record(folder).read_text())
    except (OSError, ValueError):
        return None
    summary = read_unlinked(folder / 'summary.json')
    result = read_unlinked(folder / 'result.md')
    if not isinstance(record, dict) or summary is None or \
            record.get('summary_sha256') != digest(summary) or \
            record.get('result_sha256') != digest(result):
        return None
    return summary, result


def outcome_of(summary):
    """A job's outcome as `jobs` and `status` list it. Something that may
    still run is said even when another outcome came first (`stopped`), so
    whoever reads the list checks before using the checkout again (Codex,
    on #142)."""
    try:
        read = json.loads(summary)
    except ValueError:
        return 'done, but summary.json cannot be read'
    outcome = read.get('outcome') if isinstance(read, dict) else None
    if isinstance(read, dict) and read.get('may_still_run') is True \
            and outcome != 'left-running':
        return (f'done: {outcome}; something it started may still be running (left_running '
                'says what)')
    return f'done: {outcome}'


def job_state(folder, pid=None):
    """How a job stands: its outcome once the bridge has recorded its end
    for the files that are there (ended_files), running while the bridge
    runs, or else not done, saying why."""
    return job_standing(folder, pid)[0]


def job_standing(folder, pid=None):
    """(job_state, the end files it was decided from or None), so what is
    said of a job and what is shown of it come from one reading
    (CodeRabbit, on #140). The end files are read again once the bridge is
    seen gone, since it records the end before it exits."""
    ended = ended_files(folder)
    running = ended is None and pid is not None and alive(pid)
    if ended is None and not running:
        ended = ended_files(folder)
    if ended is not None:
        return outcome_of(ended[0]), ended
    return job_unended(folder, running), None


def job_unended(folder, running):
    """How a job whose end the bridge has not recorded stands."""
    if running:
        return 'running'
    if not folder.is_dir():  # a write job's worktree, removed once read
        return ('its folder is gone: removed after the job, or taken back because it could '
                'not start, so nothing of it can be read')
    if (folder / 'done').exists() or (folder / 'summary.json').exists():
        return ('not confirmed: done or summary.json is there, but not the bridge\'s own record '
                'that it wrote them, so they may not be the bridge\'s: read the folder by hand')
    return 'ended without done: the bridge was killed before it finished'


def recent_jobs(count=10):
    """The latest jobs, each folder once, as its latest job: a job taken
    back after it was listed (its output closed) leaves its folder's name
    free, and a job of its kind started in the same second takes it."""
    latest = {}
    for entry in job_entries():
        latest.pop(entry['folder'], None)  # listed where it was last started
        latest[entry['folder']] = entry
    return [f'{folder} ({job_state(Path(folder), entry.get("pid"))})'
            for folder, entry in list(latest.items())[-count:]]


def find_job(name):
    """A job's folder from its path or its folder's name, with the process
    that runs it from the list of jobs."""
    path = Path(os.path.expanduser(name))
    if path.is_dir() and (path.parent.name == 'agent-bridge'):
        path = path.resolve()
        for entry in reversed(job_entries()):
            if Path(entry['folder']).resolve() == path:
                return path, entry.get('pid')
        return path, None
    found = {}  # the latest entry for each folder of that name
    for entry in job_entries():
        folder = Path(entry['folder'])
        if folder.name == name or str(folder) == name:
            found[str(folder)] = (folder, entry.get('pid'))
    # Jobs of one kind started in the same second in two checkouts share a
    # name: the full path tells them apart (CodeRabbit, on #140).
    if len(found) > 1:
        raise Stop(f'{len(found)} jobs are named {name} (' + ', '.join(sorted(found)) + '); '
                   'give the full path `--background` printed')
    if found:
        return next(iter(found.values()))
    raise Stop(f'no job named {name}; `python3 scripts/agent-bridge.py jobs` lists them')


def jobs(_args):
    print('\n'.join(recent_jobs(30)) or 'no jobs yet')
    return 0


def show_result(folder, pid):
    """Print a job's summary and final message; exit 0 when it finished,
    1 when it ended otherwise, 3 while it runs."""
    state, ended = job_standing(folder, pid)  # what is shown is what was checked
    if ended is None:
        print(f'{folder}: {state}')
        return 3
    summary, result = (part.decode('utf-8', errors='replace') if part is not None else ''
                       for part in ended)
    print(f'Job folder: {folder}')
    print(summary.rstrip())
    print('\n--- result.md ---')
    print(result.rstrip() or '(empty)')
    try:
        return 0 if json.loads(summary).get('ok') else 1
    except ValueError:
        return 1


def result_command(args):
    return show_result(*find_job(args.job))


def wait_command(args):
    folder, pid = find_job(args.job)
    deadline = time.monotonic() + args.minutes * 60
    while True:
        state = job_state(folder, pid)
        # A job with no known process may still be starting: wait for it.
        waiting = state == 'running' or (pid is None and state.startswith('ended without'))
        left = deadline - time.monotonic()
        if not waiting or left <= 0:
            break
        time.sleep(min(5, left))
    return show_result(folder, pid)


def review_record_path(review):
    """A review record outside every checkout and agent sandbox."""
    return Path(os.path.expanduser(CACHE)) / 'reviews' / f'{review}.json'


def write_review_record(review, record, create=False):
    """Write a private review record whole or not at all, never through a
    link: it is written under a temporary name first, then published. A
    new record is published with a hard link, which never replaces a
    record already there; an update replaces the old one. Either way a
    write that fails part way (a full disk) leaves no partial record
    behind and stops plainly (CodeRabbit, on #143)."""
    folder = review_record_path(review).parent
    try:
        # Made inside the handling, so a file where the folder goes stops
        # plainly, never in a traceback (CodeRabbit, on #143).
        folder.mkdir(parents=True, exist_ok=True, mode=0o700)
        folder.chmod(0o700)
    except OSError as error:
        again = '; this review was not kept: fix that path, then run review again' if create else ''
        raise Stop(f'could not make or protect the integration review folder {folder}: '
                   f'{error}{again}')
    path = review_record_path(review)
    data = (json.dumps(record, indent=2) + '\n').encode()
    temp = folder / f'.{review}.{secrets.token_hex(8)}'
    try:
        handle = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
        with os.fdopen(handle, 'wb') as file:
            file.write(data)
        if create:
            os.link(temp, path)
        else:
            os.replace(temp, path)
    except OSError as error:
        remove_quietly(temp)
        action = 'record' if create else 'update'
        raise Stop(f'could not {action} integration review {review}: {error}')
    if create:
        # The record is whole at its own name; a temporary name left by a
        # failed removal is never read as a review.
        remove_quietly(temp)


def remove_quietly(path):
    try:
        path.unlink()
    except OSError:
        pass


def read_review_record(review):
    """Read one bridge-created review record, refusing malformed state."""
    data = read_regular(review_record_path(review))
    try:
        record = json.loads(data) if data is not None else None
    except ValueError:
        record = None
    if not isinstance(record, dict) or record.get('version') != 1:
        raise Stop(f'no usable integration review {review}; run `review JOB` again')
    scalar = ('job', 'summary_sha256', 'checkout', 'base', 'tip')
    if any(not isinstance(record.get(key), str) for key in scalar) or not COMMIT.match(
            record['base']) or not COMMIT.match(record['tip']) or not isinstance(
                record.get('commits'), list) or any(not isinstance(commit, str)
                                                    or not COMMIT.match(commit)
                                                    for commit in record['commits']):
        raise Stop(f'integration review {review} is malformed; run `review JOB` again')
    if not isinstance(record.get('start'), str) or not COMMIT.fullmatch(record['start']):
        raise Stop('this review lacks a recorded start; run a fresh agy write job and review it')
    return record


def standard_module_names():
    names = getattr(sys, 'stdlib_module_names', None)
    if names:
        return names

    # Python 3.9 has no module list. Search only the interpreter's own
    # library and extension folders, never the checkout or site-packages.
    import pkgutil
    import sysconfig
    folders = {sysconfig.get_path('stdlib'), sysconfig.get_path('platstdlib'),
               sysconfig.get_config_var('DESTSHARED')}
    folders.discard(None)
    return set(sys.builtin_module_names).union(info.name for info in pkgutil.iter_modules(folders))


STANDARD_MODULES = {name.casefold() for name in standard_module_names()}
TRUSTED_ROOTS = (*TRUSTED_INTEGRATION_PATHS, 'scripts')
TRUSTED_SPECS = [f':(icase){path}' for path in TRUSTED_ROOTS]


def trusted_integration_path(path):
    # The owner's Mac normally uses a case-insensitive filesystem. A path
    # with different ASCII case can still replace the trusted file there.
    folded = path.casefold()
    parts = folded.split('/')
    if len(parts) > 1 and parts[0] == 'scripts':
        module = parts[1].split('.', 1)[0]
        if module in STANDARD_MODULES:
            return True
    return any(folded == trusted.casefold()
               or folded.startswith(trusted.casefold() + '/')
               for trusted in TRUSTED_INTEGRATION_PATHS)


def trusted_tree_entries(checkout, commit):
    """Trusted tree entries as (path, mode, object ID), without filters."""
    entries = []
    for entry in git(checkout, 'ls-tree', '-r', '-z', commit, raw=True).split(b'\0'):
        if not entry:
            continue
        try:
            metadata, path = entry.split(b'\t', 1)
            mode, _kind, object_id = metadata.split(b' ', 2)
        except ValueError:
            raise Stop(f'git returned a malformed trusted tree entry for {commit}')
        if trusted_integration_path(os.fsdecode(path)):
            entries.append((path, mode, object_id))
    return sorted(entries)


def trusted_index_entries(checkout):
    """Trusted index entries as (path, mode, object ID), only at stage zero."""
    entries = []
    for entry in git(checkout, 'ls-files', '--stage', '-z', '--', *TRUSTED_SPECS,
                     raw=True).split(b'\0'):
        if not entry:
            continue
        try:
            metadata, path = entry.split(b'\t', 1)
            mode, object_id, stage = metadata.split(b' ', 2)
        except ValueError:
            raise Stop('git returned a malformed trusted index entry during integration')
        if not trusted_integration_path(os.fsdecode(path)):
            continue
        if stage != b'0':
            raise Stop('refusing conflict continuation while trusted integration files have '
                       'unresolved index entries; resolve the owner changes first')
        entries.append((path, mode, object_id))
    return sorted(entries)


def refuse_changed_trusted_checkout(checkout, expected):
    """Require trusted files in both the index and worktree to match the owner changes.

    The index comparison binds path, object ID, executable mode and symlink
    type directly to the expected tree. Check tracked and untracked changes
    even where the checkout normally ignores executable-bit changes. Ignored
    local state is checked separately for collisions with incoming paths.
    """
    if trusted_index_entries(checkout) != trusted_tree_entries(checkout, expected):
        raise Stop('refusing conflict continuation because trusted integration files in the '
                   'index differ from the expected owner files; restore and stage those versions')
    changed = git(checkout, '-c', 'core.filemode=true', 'status', '--porcelain', '-z',
                  '--no-renames', '--untracked-files=all',
                  '--', *TRUSTED_SPECS, raw=True)
    # The index already matches the expected tree. Its column can legitimately
    # show changes inherited from main. Only the worktree column matters here.
    if any(item[1:2] != b' ' and trusted_integration_path(os.fsdecode(item[3:]))
           for item in changed.split(b'\0') if item):
        raise Stop('refusing conflict continuation because trusted integration files in the '
                   'working tree differ from the expected owner files; restore those versions')


def commit_paths(checkout, commit):
    names = git(checkout, 'diff-tree', '--root', '-m', '-r', '--no-renames',
                '--no-commit-id', '--name-only', '-z', commit, raw=True)
    return {os.fsdecode(name) for name in names.split(b'\0') if name}


def refuse_local_collisions(checkout, commits):
    refuse_local_paths(checkout, (name for commit in commits for name in commit_paths(checkout, commit)))


def refuse_local_paths(checkout, paths):
    # Without exclude rules ls-files includes ignored evidence under build/.
    # Check both directions of file/directory replacements before the first pick.
    incoming = {Path(name.casefold()) for name in paths}
    directories = {parent for path in incoming for parent in path.parents}
    for name in git(checkout, 'ls-files', '--others', '-z', raw=True).split(b'\0'):
        if not name:
            continue
        path = Path(os.fsdecode(name).casefold())
        if path in incoming or path in directories or any(p in incoming for p in path.parents):
            raise Stop(f'integration could overwrite a local file: {name!r}')


def refuse_trusted_changes(checkout, start, tip, commits):
    """Fail before checkout when any reviewed commit touches trusted code.

    Each commit is compared with every parent (`-m`), so a merge, a mode or
    symlink replacement, and an intermediate change later reverted all count.
    The final raw tree comparison is a second line of defense. With a
    complete commit list and ancestry check, every difference it would
    refuse today is already caught by the per-parent scan.
    """
    found = []
    for commit in commits:
        stop_point('stopped while checking the job history; run review again')
        changed = sorted(name for name in commit_paths(checkout, commit)
                         if trusted_integration_path(name))
        if changed:
            found.append(f'{commit}: {", ".join(changed)}')
    if not found and trusted_tree_entries(checkout, start) != trusted_tree_entries(checkout, tip):
        found.append(f'{tip}: trusted tree entries differ from job start {start}')
    if found:
        raise Stop('refusing fetched work that changes trusted Git hooks, agent configuration '
                   'or Python code (' + '; '.join(found) + ')')


def ended_summary_for_review(job):
    """A bridge-authenticated agy write summary and its original bytes."""
    folder, pid = find_job(job)
    state, ended = job_standing(folder, pid)
    if ended is None:
        raise Stop(f'{folder} is {state}; only a completed write job can be reviewed')
    summary_bytes, _result = ended
    try:
        summary = json.loads(summary_bytes)
    except ValueError:
        raise Stop(f'{folder} has an unreadable summary')
    integration = summary.get('integration')
    if summary.get('agent') != 'agy' or summary.get('kind') != 'write' or not isinstance(
            integration, dict):
        raise Stop(f'{folder} is not an agy write job prepared for safe integration')
    start = integration.get('start')
    if not isinstance(start, str) or not COMMIT.fullmatch(start):
        raise Stop('this job lacks a recorded starting commit; run a fresh agy write job')
    branch = integration.get('branch')
    tip = integration.get('tip')
    if integration.get('source') != AGY_FOLDER or not isinstance(branch, str) or not branch.startswith(
            'antigravity/') or not TOPIC.match(branch[len('antigravity/'):]) or not isinstance(
                tip, str) or not COMMIT.match(tip):
        raise Stop(f'{folder} has invalid integration source data')
    if summary.get('branch') != branch or summary.get('privacy_check') != 'passed' or \
            summary.get('changed_files') != [] or summary.get('outcome') not in (
                'finished', *COMMIT_DESPITE):
        raise Stop(f'{folder} is not safe to integrate: its job must have ended confined and to '
                   'its end, its branch must be clean and its trusted privacy check must have passed')
    return folder, summary, summary_bytes, integration


def literal(text, kept=''):
    """Show controls, but for those kept, literally, so that text from
    elsewhere cannot rewrite the terminal."""
    return ''.join(char if char.isprintable() or char in kept else ascii(char)[1:-1]
                   for char in text)


def review_text(data):
    """Fetched text, to be read on a terminal."""
    return literal(data.decode('utf-8', errors='backslashreplace'), '\n\t')


def check_job_history(checkout, start, tip):
    if git(checkout, 'merge-base', start, tip) != start:
        raise Stop('the job tip does not descend from its recorded start')
    commits = git(checkout, 'rev-list', f'{start}..{tip}').splitlines()
    refuse_trusted_changes(checkout, start, tip, commits)
    return set(commits)


def review_ref(review):
    return f'refs/agent-bridge/reviews/{review}'


def review_command(args):
    """Fetch and display one agy branch, bound to immutable commit IDs."""
    folder, _summary, summary_bytes, integration = ended_summary_for_review(args.job)
    checkout = brickson_checkout(os.getcwd())
    hold_checkout(checkout)
    require_clean(checkout)
    base, branch = integration_position(checkout)
    require_branch(branch)
    require_preview(checkout, base)
    review = secrets.token_hex(16)
    ref = review_ref(review)
    source = Path(os.path.expanduser(AGY_FOLDER)).resolve()
    kept = False
    try:
        git(checkout, 'fetch', '--no-tags', '--no-write-fetch-head', str(source),
            f'{integration["branch"]}:{ref}')
        # Keep the objects reachable until completion. Only the recorded
        # ID authorizes integration, even if the ref later moves.
        tip = git(checkout, 'rev-parse', '--verify', f'{ref}^{{commit}}')
        record = display_review(checkout, review, folder, summary_bytes, integration,
                                base, branch, tip)
        write_review_record(review, record, create=True)
        kept = True
    finally:
        if not kept:
            git(checkout, 'update-ref', '--no-deref', '-d', ref)
    return 0


def require_branch(branch):
    """Integration lands on the branch that was checked out at review. A
    detached HEAD has none, so the work would land on no branch
    (CodeRabbit, on #143)."""
    if not branch:
        raise Stop('HEAD is detached: check out the branch the work should land on, '
                   'then run review again')


def require_preview(checkout, base):
    """Find out, before anything is fetched or shown, whether this Git can
    preview each step integration takes (preview_tree): a pick's preview
    names its merge base, which `git merge-tree` takes from Git 2.40. A Git
    that cannot would otherwise stop integration after the owner had read
    the whole review (CodeRabbit, on #143)."""
    try:
        git(checkout, 'merge-tree', '--write-tree', '--name-only', '-z',
            f'--merge-base={base}', base, base, raw=True)
    except Stop as error:
        raise Stop('this Git cannot preview integration steps (`git merge-tree --write-tree '
                   '--merge-base`, Git 2.40 or later); use a newer Git, then run review '
                   f'again ({error})') from error


def display_review(checkout, review, folder, summary_bytes, integration, base, branch, tip):
    if tip != integration['tip']:
        raise Stop(f'agy\'s branch moved after job {folder.name}: expected {integration["tip"]}, '
                   f'fetched {tip}; review the new job instead')
    commits = git(checkout, 'rev-list', '--reverse', '--topo-order', f'{base}..{tip}').splitlines()
    if not commits:
        raise Stop(f'{tip} has no commits to integrate into {base}')
    if any(not COMMIT.match(commit) for commit in commits):
        raise Stop('git returned a non-canonical commit ID while preparing the review')
    start = integration['start']
    own = check_job_history(checkout, start, tip)
    picks = [commit for commit in commits if commit in own]
    record = {'version': 1, 'job': str(folder.resolve()), 'start': start,
              'summary_sha256': digest(summary_bytes), 'checkout': str(checkout),
              'base': base, 'branch': branch, 'tip': tip, 'commits': commits}
    # A merge brings in what was on main when the job started and this
    # branch lacks, as well as the agent's own commits; the list says which
    # is which (CodeRabbit, on #143). Commits only on this branch are not
    # incoming, so they are not listed.
    listed = [f'{commit} {"job" if commit in own else "main"}' for commit in commits]
    sections = [f'Review ID: {review}\nBase: {base}\nJob start: {start}\nFetched tip: {tip}\n'
                'Reviewed commits, oldest first ("job": the agent\'s own; "main": on main '
                'when the job started, not yet on this branch):\n' + '\n'.join(listed)]
    for commit in commits:
        stop_point('stopped while reading commits; run review again')
        shown = git(checkout, '--no-pager', 'show', '--diff-merges=separate',
                    '--no-ext-diff', '--no-textconv',
                    '--format=fuller', '--stat', '--patch', commit, raw=True)
        sections.append(review_text(shown))
    stat_text = git(checkout, '--no-pager', 'diff', '--no-ext-diff', '--no-textconv', '--stat',
                    f'{base}...{tip}', raw=True)
    diff_text = git(checkout, '--no-pager', 'diff', '--no-ext-diff', '--no-textconv',
                    f'{base}...{tip}', raw=True)
    sections += [f'Diff stat for {base}...{tip}:\n{review_text(stat_text)}',
                 f'Diff for {base}...{tip}:\n{review_text(diff_text)}',
                 'Inspect any omitted binary changes at the recorded commits.\n'
                 'After reading every section, integrate exactly this review with one of:\n'
                 f'python3 -I scripts/agent-bridge.py integrate {review} --merge']
    if picks and not git(checkout, 'rev-list', '--no-walk', '--merges', *picks):
        sections.append(f'python3 -I scripts/agent-bridge.py integrate {review} --cherry-pick '
                        + ' '.join(picks))
    stop_point('stopped before displaying the review; run review again')
    # A display failure must not leave an integration capability behind.
    if not say('\n\n'.join(sections)):
        raise Stop('the review could not be printed, so it was not kept for integration')
    return record


def reviewed_commits(checkout, record):
    """Re-establish the immutable source evidence before integration."""
    tip = git(checkout, 'rev-parse', '--verify', f'{record["tip"]}^{{commit}}')
    commits = git(checkout, 'rev-list', '--reverse', '--topo-order',
                  f'{record["base"]}..{tip}').splitlines()
    if tip != record['tip'] or commits != record['commits']:
        raise Stop('the reviewed commit graph no longer matches its integration record')
    own = check_job_history(checkout, record['start'], tip)
    return [commit for commit in commits if commit in own]


def integration_position(checkout):
    return (git(checkout, 'rev-parse', '--verify', 'HEAD'),
            git(checkout, 'symbolic-ref', '-q', 'HEAD', check=False))


def integration_git(checkout, *args):
    # These commits belong to the bridge. Never prompt for the owner's key.
    return git(checkout, '-c', 'commit.gpgsign=false', '-c', 'core.editor=true', *args)


def integration_step(checkout, review, *args):
    """One reviewed merge or pick. Git names a conflict's files on its
    standard output, which a failed git's message leaves out, so a stop at
    a conflict names them and the way on (CodeRabbit, on #143)."""
    try:
        return integration_git(checkout, *args)
    except Stop as error:
        unmerged = git(checkout, 'diff', '--name-only', '--diff-filter=U', '-z', raw=True)
        paths = [review_text(path) for path in unmerged.split(b'\0') if path]
        if not paths:
            raise
        raise Stop(f'Git stopped at a conflict in {", ".join(paths)}: resolve and stage those '
                   f'files, then use integrate {review} --continue, or --abort') from error


def checkpoint(checkout, review, record, kind, remaining):
    """Save progress before honoring a signal, including after the last commit."""
    head, branch = integration_position(checkout)
    if branch != record['branch'] or ('operation' not in record and head != record['base']):
        raise Stop('the destination changed during integration; return to the reviewed branch')
    record['operation'] = {'kind': kind, 'head': head, 'branch': branch,
                           'remaining': remaining}
    write_review_record(review, record)
    stop_point(f'integration stopped after Git finished; use integrate {review} '
               '--continue or --abort')


def finish_integration(checkout, review, record, aborted=False):
    # If cleanup fails, a surviving record must not authorize another reset.
    record['completed'] = 'aborted' if aborted else 'finished'
    write_review_record(review, record)
    return clean_up_integration(checkout, review, record)


def completed_state(record):
    # Records made before the state was kept say only True: finished.
    return 'aborted' if record['completed'] == 'aborted' else 'finished'


def clean_up_integration(checkout, review, record):
    """Remove what a completed integration leaves: the private ref that
    kept the reviewed commits, and the record, except the receipt of a
    finished integration that dropped empty picks. Only this is retried:
    a completed record never authorizes another merge, pick or reset
    (CodeRabbit, on #143)."""
    state = completed_state(record)
    retry = f'run `integrate {review} --continue` to remove what is left'
    try:
        git(checkout, 'update-ref', '--no-deref', '-d', review_ref(review))
    except Stop as error:
        raise Stop(f'integration {state} but could not remove its review ref ({error}); {retry}')
    if state == 'finished' and record.get('dropped'):
        say('dropped empty cherry-picks: ' + ', '.join(record['dropped']))
    else:
        try:
            review_record_path(review).unlink()
        except FileNotFoundError:
            pass
        except OSError as error:
            raise Stop(f'integration {state} but could not remove review {review}: {error}; '
                       f'{retry}')
    return 0


def remember_result(checkout, review, record, tree):
    """Bind a possible uncheckpointed commit to its parent and exact contents."""
    operation = record['operation']
    operation['tree'] = tree
    write_review_record(review, record)
    stop_point(f'stopped before applying changes; use integrate {review} --continue or --abort')
    if integration_position(checkout) != (operation['head'], record['branch']):
        raise Stop('the destination changed during integration; return to the reviewed branch')


def require_merged_tip(checkout, record):
    if git(checkout, 'merge-base', record['tip'], 'HEAD') != record['tip']:
        raise Stop('merge did not include the reviewed tip; use --continue or --abort')


def verify_result(checkout, tree):
    if git(checkout, 'rev-parse', 'HEAD^{tree}') != tree:
        raise Stop('Git result differs from the preview; inspect the branch before --abort')


def apply_reviewed(checkout, review, record, kind, commits):
    # Keep the queue here, outside Git's replaceable sequencer. Each checkpoint
    # describes the current HEAD and exactly what still needs to be applied.
    checkpoint(checkout, review, record, kind, commits)
    for index, commit in enumerate(commits):
        tree = checked_result_tree(checkout, record, kind, commit)
        remember_result(checkout, review, record, tree)
        if kind == 'merge':
            # merge-tree does not read the destination's strategy options.
            branch = record['branch'].removeprefix('refs/heads/')
            options = ['-c', f'branch.{branch}.mergeOptions='] if branch else []
            integration_step(checkout, review, *options,
                             'merge', '--no-edit', '--commit', '--no-squash',
                             '--no-overwrite-ignore', commit)
            require_merged_tip(checkout, record)
        else:
            integration_step(checkout, review, 'cherry-pick', commit)
        verify_result(checkout, tree)
        checkpoint(checkout, review, record, kind, commits[index + 1:])
    if kind == 'merge' and not commits:
        require_merged_tip(checkout, record)
    return finish_integration(checkout, review, record)


def preview_tree(checkout, head, tip, *options):
    """Compute Git's result without changing HEAD, the index or the worktree.

    A conflict outside protected paths can still be resolved by the owner.
    Git returns 1 for conflicts, with a tree followed by NUL-separated paths.
    """
    result = git(checkout, 'merge-tree', '--write-tree', '--name-only', '-z',
                 *options, head, tip, raw=True, check=False).split(b'\0')
    tree = os.fsdecode(result[0])
    if len(result) < 2 or not COMMIT.fullmatch(tree):
        raise Stop('could not preview the integration; abort and check Git merge-tree support')
    for path in result[1:]:
        if not path:
            break
        if trusted_integration_path(os.fsdecode(path)):
            raise Stop('trusted files conflict; use --abort, reconcile main and run a fresh agy write job')
    return tree


def expected_trusted_tree(checkout, record, kind):
    # Only a merge can bring in owner changes from main up to job start.
    if kind == 'cherry-pick':
        return record['base']
    return preview_tree(checkout, record['base'], record['start'])


def checked_result_tree(checkout, record, kind, commit):
    # An owner rename can carry an edit to an ordinary file into a hook.
    # Preview each pick on the preceding result, using its original parent
    # as the merge base, just as Git does when replaying a commit.
    options = [f'--merge-base={commit}^'] if kind == 'cherry-pick' else []
    result = preview_tree(checkout, record['operation']['head'], commit, *options)
    # Directory renames can relocate a new file even in a conflicted pick.
    paths = git(checkout, 'diff-tree', '-r', '--no-renames', '--name-only', '-z',
                record['operation']['head'], result, raw=True)
    refuse_local_paths(checkout, (os.fsdecode(path) for path in paths.split(b'\0') if path))
    expected = expected_trusted_tree(checkout, record, kind)
    if trusted_tree_entries(checkout, result) != trusted_tree_entries(checkout, expected):
        raise Stop('refusing a result that changes trusted files; use --abort, reconcile '
                   'the owner changes and run a fresh agy write job')
    return result


def already_applied(checkout, operation, head):
    """A hard kill can leave exactly one step ahead of the saved position."""
    if not operation['remaining'] or not operation.get('tree'):
        return False
    if git(checkout, 'rev-parse', f'{head}^{{tree}}') != operation['tree']:
        return False
    parents = [operation['head']]
    if operation['kind'] == 'merge':
        tip = operation['remaining'][0]
        if head == tip:  # Fast-forward.
            return True
        parents.append(tip)
    return git(checkout, 'show', '-s', '--format=%P', head).split() == parents


def already_skipped(checkout, operation, head):
    """A hard kill can land after Git skipped an empty pick (its marker is
    gone and HEAD has not moved) and before the bridge saved it."""
    return (operation['kind'] == 'cherry-pick' and bool(operation['remaining'])
            and operation.get('skip') == operation['remaining'][0]
            and head == operation['head']
            and git(checkout, 'rev-parse', f'{head}^{{tree}}') == operation.get('tree'))


def resume_integration(checkout, review, record, abort):
    operation = record.get('operation')
    if not isinstance(operation, dict) or operation.get('kind') not in ('merge', 'cherry-pick'):
        raise Stop(f'integration review {review} has no operation to resume')
    if operation.get('aborting') and not abort:
        raise Stop(f'integration review {review} was stopped while it aborted; use '
                   f'integrate {review} --abort to finish')
    kind = operation['kind']
    remaining = operation['remaining']
    git_dir = Path(git(checkout, 'rev-parse', '--absolute-git-dir'))
    marker = 'MERGE_HEAD' if kind == 'merge' else 'CHERRY_PICK_HEAD'
    pending = read_regular(git_dir / marker)
    other = 'CHERRY_PICK_HEAD' if kind == 'merge' else 'MERGE_HEAD'
    head, branch = integration_position(checkout)
    if (branch != record['branch'] or git(checkout, 'merge-base', record['base'], head) != record['base']
            or (git_dir / 'sequencer').exists() or (git_dir / other).exists()
            or (pending is not None and
                (not remaining or pending.strip() != remaining[0].encode()))):
        raise Stop(f'integration review {review} has no matching {kind} conflict to continue')
    if abort:
        # A file removed by an earlier pick may now hold ignored local work.
        # Restoring the base would overwrite it even with reset --keep.
        # Unselected and future picks have written nothing to undo.
        undo = set(git(checkout, 'rev-list', f'{record["base"]}..{head}').splitlines())
        if pending is not None:
            undo.update(record['commits'] if kind == 'merge' else remaining[:1])
        refuse_local_collisions(checkout, undo)
        # Saved before Git undoes anything, so a stop part way through
        # leaves a review only --abort finishes, never one --continue
        # would apply again (CodeRabbit, on #143).
        operation['aborting'] = True
        write_review_record(review, record)
        if pending is not None:
            integration_git(checkout, kind, '--abort')
        require_clean(checkout)
        if head != record['base']:
            integration_git(checkout, 'reset', '--keep', record['base'])
        finish_integration(checkout, review, record, aborted=True)
        say(f'integration aborted at {record["base"]}')
        return 0

    if head != operation['head']:
        if pending is not None or not already_applied(checkout, operation, head):
            raise Stop('HEAD does not match the recorded step; inspect the branch before --abort')
        remaining = remaining[1:]
    elif pending is None and already_skipped(checkout, operation, head):
        record.setdefault('dropped', []).append(remaining[0])
        remaining = remaining[1:]
    if pending is None:
        require_clean(checkout)
        refuse_local_collisions(checkout, record['commits'] if kind == 'merge' else remaining)
    else:
        refuse_changed_trusted_checkout(checkout, expected_trusted_tree(checkout, record, kind))
        refuse_local_collisions(checkout, remaining[1:])
        tree = git(checkout, 'write-tree')
        empty = kind == 'cherry-pick' and tree == git(checkout, 'rev-parse', 'HEAD^{tree}')
        # Saved before Git skips, so a kill before the next checkpoint is
        # read as a skip, never replayed into the same conflict.
        operation['skip'] = remaining[0] if empty else None
        remember_result(checkout, review, record, tree)
        if empty:
            integration_git(checkout, kind, '--skip')
            record.setdefault('dropped', []).append(remaining[0])
        else:
            integration_git(checkout, kind, '--continue')
        verify_result(checkout, tree)
        remaining = remaining[1:]
    return apply_reviewed(checkout, review, record, kind, remaining)


def integrate_command(args):
    """Integrate only the commit IDs captured by `review`."""
    checkout = brickson_checkout(os.getcwd())
    hold_checkout(checkout)
    record = read_review_record(args.review)
    if str(checkout) != record['checkout']:
        raise Stop(f'integration review {args.review} belongs to {record["checkout"]}, not {checkout}')
    if record.get('completed'):
        state = completed_state(record)
        if not args.continue_integration:
            raise Stop(f'this integration already {state}')
        clean_up_integration(checkout, args.review, record)
        say(f'integration {args.review} already {state}; nothing was applied or undone')
        return 0
    if args.continue_integration or args.abort:
        return resume_integration(checkout, args.review, record, args.abort)
    if record.get('operation') is not None:
        raise Stop(f'integration review {args.review} already started; resolve its conflicts and '
                   'use `--continue`')
    if not record.get('branch'):
        raise Stop(f'review {args.review} names no branch to land on (HEAD was detached at '
                   'review): check out that branch, then run review again')
    require_clean(checkout)
    if integration_position(checkout) != (record['base'], record.get('branch')):
        raise Stop(f'{checkout} moved after review {args.review}; run `review JOB` again')
    commits = reviewed_commits(checkout, record)
    if args.merge:
        refuse_local_collisions(checkout, record['commits'])
        return apply_reviewed(checkout, args.review, record, 'merge', [record['tip']])
    selected = args.cherry_pick or []
    if any(not COMMIT.match(commit) or commit not in commits for commit in selected):
        raise Stop('every cherry-pick must be a full commit ID from this review')
    positions = [commits.index(commit) for commit in selected]
    if len(set(selected)) != len(selected) or positions != sorted(positions):
        raise Stop('reviewed commits must be cherry-picked once, in their reviewed order')
    if git(checkout, 'rev-list', '--no-walk', '--merges', *selected):
        raise Stop('cannot cherry-pick a merge commit without choosing a parent; use reviewed merge')
    refuse_local_collisions(checkout, selected)
    return apply_reviewed(checkout, args.review, record, 'cherry-pick', selected)


def parse(argv):
    parser = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    sub = parser.add_subparsers(dest='kind', required=True)
    review = sub.add_parser('codex-review', help='Codex reviews this branch against a base, read-only')
    review.add_argument('--base', default='origin/main')
    for name in ('codex', 'agy'):
        job = sub.add_parser(name, help=f'give {name} a brief')
        job.add_argument('--brief', required=True, help='a file holding the job, at most 64 KiB')
        job.add_argument('--write', action='store_true', help='let it commit on a new branch')
        job.add_argument('--branch', help='the topic of that branch (with --write)')
    sub.choices['codex'].add_argument('--mcp', action='append', default=[],
                                      help='an MCP server from Codex\'s settings to leave on '
                                           '(repeatable); every other one is off')
    sub.choices['codex'].add_argument('--room', metavar='NAME',
                                      help='work in a folder of its own, '
                                           f'{ROOMS}/<NAME>/desk, and see nothing else')
    for name in ('codex-review', 'codex', 'agy'):
        child = sub.choices[name]
        child.add_argument('--model', help='a model the agent offers now (`status` lists them)')
        child.add_argument('--effort', help='a reasoning effort the model takes')
        if name != 'agy':
            child.add_argument('--worktree', help='the Brickson worktree to work in')
        child.add_argument('--timeout', type=float, default=30, help='minutes (default 30)')
        child.add_argument('--background', action='store_true',
                           help='run detached; the job folder is printed once the job is set up, or '
                                'why it was refused')
    sub.add_parser('status', help='what is installed, signed in and ready')
    sub.add_parser('jobs', help='the jobs started on this Mac, and how each stands')
    for name, words in (('result', 'print a job\'s summary and final message'),
                        ('wait', 'wait for a job to end, then print its result')):
        child = sub.add_parser(name, help=words)
        child.add_argument('job', help='the job folder, or its name')
        if name == 'wait':
            child.add_argument('--minutes', type=float, default=9,
                               help='how long to wait, at most 45 (default 9)')
    review_job = sub.add_parser('review', help='safely fetch and show an agy write job')
    review_job.add_argument('job', help='the completed agy job folder, or its name')
    integrate = sub.add_parser('integrate', help='merge or cherry-pick one recorded review')
    integrate.add_argument('review', help='the review ID printed by `review JOB`')
    choice = integrate.add_mutually_exclusive_group(required=True)
    choice.add_argument('--merge', action='store_true', help='merge the exact reviewed tip')
    choice.add_argument('--cherry-pick', nargs='+', metavar='COMMIT',
                        help='cherry-pick reviewed full commit IDs in their reviewed order')
    choice.add_argument('--continue', dest='continue_integration', action='store_true',
                        help='continue this review\'s merge or cherry-pick after conflicts')
    choice.add_argument('--abort', action='store_true', help='undo this integration')
    args = parser.parse_args(argv)
    if args.kind in ('review', 'integrate'):
        if not sys.flags.isolated:
            parser.error(f'run python3 -I scripts/agent-bridge.py {args.kind} ...')
    if getattr(args, 'brief', None) is not None and not Path(os.path.expanduser(args.brief)).is_file():
        parser.error(f'--brief: no such file: {args.brief}')
    if getattr(args, 'write', False) and not (args.branch and TOPIC.match(args.branch)):
        parser.error('--write needs --branch <topic>, lowercase letters, digits and dashes')
    if getattr(args, 'branch', None) and not getattr(args, 'write', False):
        parser.error('--branch is only for --write')
    if getattr(args, 'room', None) is not None:
        if not TOPIC.match(args.room):
            parser.error('--room takes a name of lowercase letters, digits and dashes')
        if args.write or args.worktree:
            parser.error('--room is a folder of its own: it takes no --write and no --worktree')
    # Python reads "nan" and "inf" as numbers too: with either, Codex would
    # run with no limit and agy's set-up would end in a Python error
    # (CodeRabbit, on #140's last push). So does a number of minutes that is
    # too large to be a number of seconds (CodeRabbit, on #142).
    timeout = getattr(args, 'timeout', 1)
    if not (math.isfinite(timeout) and math.isfinite(timeout * 60)) or timeout <= 0:
        parser.error('--timeout must be a number of minutes more than 0')
    if args.kind == 'agy' and args.timeout < 1:
        # agy gets the limit itself (--print-timeout), and the bridge once
        # raised a shorter one to a minute without saying so.
        parser.error('--timeout for agy must be at least 1 minute')
    if not 0 < getattr(args, 'minutes', 1) <= 45:
        parser.error('--minutes must be more than 0 and at most 45: a Remote Control session '
                     'stops after about 60 idle minutes')
    for name in getattr(args, 'mcp', None) or []:
        if not SERVER.match(name):
            parser.error(f'--mcp: {name!r} is not a server name')
    if getattr(args, 'review', None) is not None and not REVIEW_ID.match(args.review):
        parser.error('--review must be the 32-character ID printed by `review JOB`')
    return args


def announced_folder(text):
    """The job folder a background job's log names (announce_job), once its
    whole line is there, or None: the job writes a long line in parts
    (write_line), and a line read before its end is never taken for the
    folder (CodeRabbit, on #146)."""
    found = re.search(r'^Job folder: (.+)\n', text, re.M)
    return found.group(1) if found else None


def start_background(args, argv):
    """Start the job detached, in a session of its own, kept awake by
    caffeinate where the Mac has it, and print its job folder once the job
    is set up (announce_job). A job refused before then, by a check or a
    step of its set-up, prints why here, with its exit code."""
    cache = Path(os.path.expanduser(CACHE))
    cache.mkdir(parents=True, exist_ok=True)
    rest = [part for part in argv if part != '--background']
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    handle, path = tempfile.mkstemp(prefix=f'{stamp}-{args.kind}-', suffix='.log', dir=str(cache))
    awake = shutil.which('caffeinate')
    command = ([awake, '-i'] if awake else []) + [sys.executable, os.path.abspath(__file__), *rest]
    with os.fdopen(handle, 'w') as output:
        child = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=output, stderr=output,
                                 start_new_session=True, cwd=os.getcwd())
    deadline = time.monotonic() + 300
    while True:
        # Asked before the log is read, so a job that has ended has written
        # all of it: one that ends between the two is never taken as having
        # made no folder.
        code = child.poll()
        text = Path(path).read_text(errors='replace')
        found = announced_folder(text)
        if found:
            if not say(f'Job folder: {found}\nRunning in the background (its log: '
                       f'{path}). `python3 scripts/agent-bridge.py wait {found}` waits '
                       'for it; summary.json, then done, appear when it ends.'):
                # The job runs on: it was set up, and its own output is its
                # log (review of #140 before its last push).
                say('agent-bridge: the job runs in the background, but its folder could not be '
                    f'printed (the output is closed); its log is {path}, and `python3 '
                    'scripts/agent-bridge.py jobs` lists it', sys.stderr)
            return 0
        if code is not None:
            say(text, sys.stderr, end='')
            return code or 2
        if time.monotonic() > deadline:
            say(f'The job started in the background but printed no job folder in 5 minutes '
                f'(it may still be setting up); its log is {path}')
            return 3
        time.sleep(0.2)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    args = parse(argv)
    if getattr(args, 'background', False):
        return start_background(args, argv)
    handlers = {'codex-review': codex_review, 'agy': agy_job,
                'codex': codex_room if getattr(args, 'room', None) else codex_job,
                'status': status, 'jobs': jobs, 'result': result_command, 'wait': wait_command,
                'review': review_command, 'integrate': integrate_command}
    # Review and integration keep the checkout lock until Git exits and
    # save integration progress before acting on a stop.
    # For a job's whole run, from its first check to its done, and for
    # `status`, a stop is noted, never raised where it lands (note_stop):
    # each step reads the note, and a question or check under way ends at
    # once with all it started (child_run), which runs in a session of its
    # own that a stop for the bridge alone never reaches (Codex, on #142).
    # `jobs`, `result`, `wait` and a background job's
    # launcher keep Python's own handling, so Ctrl-C ends them at once.
    if args.kind in ('codex-review', 'codex', 'agy', 'status', 'review', 'integrate'):
        previous = {sig: signal.signal(sig, note_stop) for sig in SIGNALS}
    else:
        previous = {}
    try:
        answer = handlers[args.kind](args)
    except Stop as error:
        say(f'agent-bridge: {error}', sys.stderr)
        return 2
    except StatusStopped:
        say('agent-bridge: status was told to stop', sys.stderr)
        return 2
    finally:
        for sig, handler in previous.items():
            signal.signal(sig, handler)
    if isinstance(answer, int):
        return answer
    _out, summary = answer
    say(json.dumps(summary, indent=2))
    return 0 if summary['ok'] else 1


if __name__ == '__main__':
    sys.exit(main())
