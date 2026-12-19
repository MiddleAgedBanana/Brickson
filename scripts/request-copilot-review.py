#!/usr/bin/env python3
"""Ask for Copilot's review of a pull request: once, and only when the
pull request changes code. With --check, ask nothing and say whether a
request is still owed.

Every agent that opens a pull request here runs it right after opening
(AGENTS.md, "Reviews and updates on GitHub"; docs/DECISIONS.md, "Code
review", 2026-12-19). It needs only a signed-in `gh`, so a cloud thread,
the owner's Mac, Codex and Antigravity all ask the same way:

    python3 scripts/request-copilot-review.py 152
    python3 scripts/request-copilot-review.py --check 152

It decides from GitHub's own record, which every session reads alike:
- a pull request whose every changed file is a document (a `.md` file,
  or any file under `docs/`) gets no request;
- one that Copilot was already asked to review, or has reviewed, gets
  none again;
- one where GitHub declined an earlier request gets none again: the
  script left a comment saying so, which counts only word for word and
  only from the repository's owner or someone it lets write.
Otherwise it asks through GitHub's endpoint for Copilot code review,
POST /repos/{owner}/{repo}/pulls/{number}/copilot-code-review.

Exit status: 0 when nothing more is owed (asked now, asked before,
documents only, or declined before); 3 when GitHub declined the request
just now (say so in the thread; if the comment could not be left, or it
is not known whether it was, run it again later: a decline spends
nothing); 1 when nothing could be asked or read, or the history is too
long to read whole (nothing was spent: say so, or run it again later),
or GitHub's answer to the request was lost or was its own failure, so it
is not known whether it took the request (run it again later: it reads
the history first); 2 for a wrong command line. With --check: 0
when nothing is owed, 1 when a request is owed, 4 when GitHub's record
could not be read, so nobody can tell.
"""

import argparse
import json
import re
import subprocess
import sys

REPOSITORY = 'MiddleAgedBanana/Brickson'
# Every call goes to github.com, whatever GH_HOST says.
HOST = 'github.com'
# How Copilot's reviewer shows on GitHub: "Copilot" in a pull request's
# timeline, the bot's own name in its list of reviews.
COPILOT_LOGINS = {'copilot', 'copilot-pull-request-reviewer',
                  'copilot-pull-request-reviewer[bot]'}
MARKER = '<!-- brickson-copilot-request: declined -->'
PAGE_SIZE = 100
# GitHub lists at most 3,000 files of a pull request; past that, the rest
# are unseen and the pull request counts as code.
MAX_PAGES = 30
# A pull request's timeline and comments are read to the end, up to
# 30,000 of each; a longer history cannot show that Copilot was never
# asked, so nothing is asked.
HISTORY_PAGES = 300

DECLINED_COMMENT = (
    'GitHub did not start Copilot\'s review of this pull request: '
    '`{reason}` (HTTP {status}). An agent asks once per pull request, so '
    'it is not asked for again here (docs/DECISIONS.md, "Code review").\n\n'
    'Posted by `scripts/request-copilot-review.py`.\n\n' + MARKER + '\n')
REASON = r'[A-Z][A-Z0-9_]{0,63}'
# Anyone can comment on a public pull request, so only the script's own
# comment, word for word, counts as the record of a decline, and only
# when the repository's owner or someone it lets write left it.
DECLINE_RECORD = re.compile(re.escape(DECLINED_COMMENT.strip())
                            .replace(re.escape('{reason}'), REASON)
                            .replace(re.escape('{status}'), '[0-9]{3}'))
RECORDERS = {'OWNER', 'MEMBER', 'COLLABORATOR'}


class GitHubError(Exception):
    """GitHub could not be read or asked; nothing was spent."""


def run_gh(arguments):
    """Run `gh` with these arguments, never on a terminal: (exit code,
    output, error output)."""
    try:
        done = subprocess.run(['gh'] + arguments, stdin=subprocess.DEVNULL,
                              capture_output=True, text=True, timeout=120)
    except FileNotFoundError:
        raise GitHubError('gh is not installed') from None
    except subprocess.TimeoutExpired:
        raise GitHubError('gh did not answer within two minutes') from None
    return done.returncode, done.stdout, done.stderr


def api(path, method='GET', fields=()):
    """One REST call to github.com through `gh api --include`: (HTTP
    status, decoded JSON body or None). `gh` exits 1 on any status of 400
    or more, so the status line it prints is what counts."""
    arguments = ['api', '--hostname', HOST, '--include', '--method', method, path]
    for name, value in fields:
        arguments += ['--raw-field', f'{name}={value}']
    code, output, error = run_gh(arguments)
    match = re.match(r'HTTP/\S+ (\d{3})\b', output)
    if not match:
        raise GitHubError(f'gh gave no HTTP status (exit {code}): '
                          f'{error.strip()[:200] or "no message"}')
    parts = re.split(r'\r?\n\r?\n', output, maxsplit=1)
    body = parts[1].strip() if len(parts) == 2 else ''
    try:
        data = json.loads(body) if body else None
    except ValueError:
        data = None
    return int(match.group(1)), data


def read_all(path, pages=MAX_PAGES):
    """Every item of a list GitHub gives in pages of 100, up to this many
    pages: (the items, whether that was the whole list)."""
    items = []
    for page in range(1, pages + 1):
        separator = '&' if '?' in path else '?'
        status, data = api(f'{path}{separator}per_page={PAGE_SIZE}&page={page}')
        if status != 200 or not isinstance(data, list):
            raise GitHubError(f'GitHub answered {status} for {path}')
        items += data
        if len(data) < PAGE_SIZE:
            return items, True
    return items, False


def is_document(path):
    return isinstance(path, str) and (path.endswith('.md') or path.startswith('docs/'))


def changes_code(number, pull):
    """Whether any changed file, or a renamed file's old name, is not a
    document. A list GitHub cuts short counts as code."""
    files, whole = read_all(f'repos/{REPOSITORY}/pulls/{number}/files')
    if not whole or len(files) < (pull.get('changed_files') or 0):
        return True
    for entry in files:
        if not isinstance(entry, dict):
            return True
        names = [entry.get('filename')]
        if entry.get('previous_filename') is not None:
            names.append(entry.get('previous_filename'))
        if not all(is_document(name) for name in names):
            return True
    return False


def login(value):
    return value.get('login', '') if isinstance(value, dict) else ''


def copilot(value):
    return str(login(value)).lower() in COPILOT_LOGINS


def history(number, kind):
    """A pull request's whole timeline or comments: (the items, whether
    that was all of them)."""
    return read_all(f'repos/{REPOSITORY}/issues/{number}/{kind}', HISTORY_PAGES)


def cut_short(kind):
    return GitHubError(f'its {kind} is longer than {HISTORY_PAGES * PAGE_SIZE:,} entries, '
                       f'too long to be sure Copilot was never asked')


def decline_record(comment):
    """Whether a comment is the script's record of a decline, left by
    someone the repository lets write."""
    if not isinstance(comment, dict) or not isinstance(comment.get('user'), dict):
        return False
    body = str(comment.get('body', '')).replace('\r\n', '\n').strip()
    return (comment['user'].get('type') == 'User'
            and comment.get('author_association') in RECORDERS
            and DECLINE_RECORD.fullmatch(body) is not None)


def earlier_answer(number):
    """Why no request is owed because of an earlier one, or None. An
    answer counts wherever it is read; its absence counts only once the
    whole history is read."""
    events, whole = history(number, 'timeline')
    for event in events:
        if not isinstance(event, dict):
            continue
        if event.get('event') == 'review_requested' and copilot(event.get('requested_reviewer')):
            return 'Copilot\'s review was already requested'
        if event.get('event') == 'reviewed' and copilot(event.get('user')):
            return 'Copilot has already reviewed it'
    if not whole:
        raise cut_short('timeline')
    comments, whole = history(number, 'comments')
    if any(decline_record(comment) for comment in comments):
        return 'GitHub declined an earlier request, said in a comment on it'
    if not whole:
        raise cut_short('comments')
    return None


def owed(number, asking):
    """(None, why nothing is owed) or (the pull request, None)."""
    status, pull = api(f'repos/{REPOSITORY}/pulls/{number}')
    if status != 200 or not isinstance(pull, dict):
        raise GitHubError(f'GitHub answered {status} for pull request #{number}')
    if asking and pull.get('state') != 'open':
        raise GitHubError(f'pull request #{number} is not open')
    if not changes_code(number, pull):
        return None, 'it changes only documents, which get no Copilot review'
    reason = earlier_answer(number)
    if reason:
        return None, reason
    return pull, None


def failure_reason(data):
    reason = data.get('failure_reason') if isinstance(data, dict) else None
    if isinstance(reason, str) and re.fullmatch(REASON, reason):
        return reason
    return None


def unknown(status):
    """Whether a POST's answer leaves it unknown if GitHub acted on it: no
    status at all (a lost answer, a timeout) or GitHub's own failure (5xx)."""
    return status is None or status >= 500


def ask(number):
    """Ask once, and say what happened; the exit status."""
    try:
        status, data = api(f'repos/{REPOSITORY}/pulls/{number}/copilot-code-review', 'POST')
        lost = ''
    except GitHubError as error:
        status, data, lost = None, None, str(error)
    if unknown(status):
        print(f'It is not known whether GitHub took the request for Copilot\'s review of '
              f'#{number} ({lost or f"HTTP {status}"}). Run this again later: it reads the '
              f'pull request\'s history first and asks only if no request shows there.',
              file=sys.stderr)
        return 1
    if status == 201:
        print(f'Copilot\'s review of #{number} is requested.')
        return 0
    if status == 409:
        print(f'Copilot\'s review of #{number} was already pending; nothing more was asked.')
        return 0
    reason = failure_reason(data)
    declined = ((status == 422 and reason and reason != 'INVALID_REVIEW_EFFORT')
                or (status == 403 and reason == 'ACTOR_FLAGGED'))
    if not declined:
        print(f'GitHub answered {status} ({reason or "no reason given"}), so nothing was '
              f'requested for #{number} and nothing was spent. Run this again later; if it '
              f'keeps failing, say so in the thread.', file=sys.stderr)
        return 1
    print(f'GitHub declined Copilot\'s review of #{number}: {reason} (HTTP {status}). '
          f'Say so in the thread.')
    try:
        comment_status, _ = api(f'repos/{REPOSITORY}/issues/{number}/comments', 'POST',
                                [('body', DECLINED_COMMENT.format(reason=reason, status=status))])
        left = f'HTTP {comment_status}'
    except GitHubError as error:
        comment_status, left = None, str(error)
    if comment_status == 201:
        print('A comment on the pull request records it, so it is not asked for again.')
    elif unknown(comment_status):
        print(f'It is not known whether the comment that records it was left ({left}): '
              f'run this again later. If the record is there, it asks nothing; if not, it '
              f'asks once more, which a decline makes free, and records the answer.',
              file=sys.stderr)
    else:
        print(f'The comment that records it could not be left ({left}), '
              f'so --check still says it is owed: run this again later. A declined request '
              f'spends nothing, so it asks once more and records the answer.', file=sys.stderr)
    return 3


def pull_number(text):
    if not re.fullmatch(r'[1-9][0-9]{0,8}', text):
        raise argparse.ArgumentTypeError('a pull request number, such as 152')
    return int(text)


def main(argv=None):
    parser = argparse.ArgumentParser(
        description='Ask for Copilot\'s review of a pull request, once, when it changes code.')
    parser.add_argument('--check', action='store_true',
                        help='ask nothing; exit 1 when a request is still owed')
    parser.add_argument('number', type=pull_number, help='the pull request number')
    arguments = parser.parse_args(argv)
    try:
        pull, reason = owed(arguments.number, asking=not arguments.check)
        if pull is None:
            print(f'No Copilot request is owed on #{arguments.number}: {reason}.')
            return 0
        if arguments.check:
            print(f'Copilot\'s review of #{arguments.number} is owed and was never requested: '
                  f'run python3 scripts/request-copilot-review.py {arguments.number}')
            return 1
        return ask(arguments.number)
    except GitHubError as error:
        if arguments.check:
            print(f'Could not tell whether Copilot\'s review of #{arguments.number} is owed: '
                  f'{error}.', file=sys.stderr)
            return 4
        print(f'Nothing was requested for #{arguments.number}: {error}.', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
