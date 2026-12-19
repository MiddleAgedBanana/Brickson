#!/usr/bin/env python3
"""Tests for scripts/request-copilot-review.py: every agent asks for
Copilot's review once on a pull request that changes code, never on one
that changes only documents, and a missed request is caught
(docs/DECISIONS.md, "Code review", 2026-12-19).

GitHub is never reached: a stand-in for `gh` answers from a made-up pull
request. Run with `python3 scripts/test-copilot-review.py`.
"""

import importlib.util
import io
import json
import os
import pty
import shlex
import stat
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from urllib.parse import parse_qsl

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / 'scripts' / 'request-copilot-review.py'
REPO = 'repos/MiddleAgedBanana/Brickson'


def load():
    spec = importlib.util.spec_from_file_location('request_copilot_review', SCRIPT)
    module = importlib.util.module_from_spec(spec)
    sys.dont_write_bytecode = True
    spec.loader.exec_module(module)
    return module


def response(status, body):
    """What `gh api --include` prints: the status line, headers, a blank
    line and the body, with the line endings GitHub's answers have."""
    text = '' if body is None else json.dumps(body)
    return (f'HTTP/1.1 {status} Whatever\nContent-Type: application/json\r\n'
            f'X-Github-Api-Version-Selected: 2022-11-28\r\n\r\n{text}')


def file(name, previous=None):
    entry = {'filename': name, 'status': 'modified'}
    if previous is not None:
        entry.update(status='renamed', previous_filename=previous)
    return entry


def requested(name='Copilot'):
    return {'event': 'review_requested', 'requested_reviewer': {'login': name, 'type': 'Bot'}}


def reviewed(name='Copilot'):
    return {'event': 'reviewed', 'user': {'login': name, 'type': 'Bot'}, 'state': 'commented'}


def record(body=None, association='OWNER', kind='User'):
    """A comment on the pull request; by default the script's own record
    of a decline, left by the repository's owner."""
    if body is None:
        body = load().DECLINED_COMMENT.format(reason='QUOTA_EXCEEDED', status=422)
    return {'body': body, 'user': {'login': 'someone', 'type': kind},
            'author_association': association}


class FakeGitHub:
    """A made-up pull request #12, answering `gh api` as GitHub would."""

    def __init__(self, files=(file('Brickson/App.swift'),), changed=None, timeline=(),
                 comments=(), state='open', answer=(201, {'state': 'PENDING'}),
                 comment_answer=201, broken=(), lost=()):
        self.files, self.timeline, self.comments = list(files), list(timeline), list(comments)
        self.changed = len(self.files) if changed is None else changed
        self.state, self.answer, self.comment_answer = state, answer, comment_answer
        self.broken, self.lost = set(broken), set(lost)
        self.calls = []

    def posts(self):
        return [call for call in self.calls if call[0] == 'POST']

    def __call__(self, arguments):
        assert arguments[:5] == ['api', '--hostname', 'github.com', '--include',
                                 '--method'], arguments
        method, path, rest = arguments[5], arguments[6], arguments[7:]
        fields = dict(rest[index + 1].split('=', 1) for index in range(0, len(rest), 2)
                      if rest[index] == '--raw-field')
        self.calls.append((method, path, fields))
        route, _, query = path.partition('?')
        if route in self.broken or f'{method} {route}' in self.broken:
            return 1, '', 'gh: could not connect'
        status, body = self.route(method, route, dict(parse_qsl(query)), fields)
        if f'{method} {route}' in self.lost:  # GitHub acted; its answer never came back
            return 1, '', 'gh: connection reset'
        return (0 if status < 400 else 1), response(status, body), ''

    def route(self, method, route, query, fields):
        lists = {f'{REPO}/pulls/12/files': self.files,
                 f'{REPO}/issues/12/timeline': self.timeline,
                 f'{REPO}/issues/12/comments': self.comments}
        if method == 'GET' and route == f'{REPO}/pulls/12':
            return 200, {'number': 12, 'state': self.state, 'changed_files': self.changed}
        if method == 'GET' and route in lists:
            size, page = int(query.get('per_page', 30)), int(query.get('page', 1))
            return 200, lists[route][(page - 1) * size:page * size]
        if method == 'POST' and route == f'{REPO}/pulls/12/copilot-code-review':
            if self.answer[0] == 201:  # GitHub's timeline shows the request at once
                self.timeline.append(requested())
            return self.answer
        if method == 'POST' and route == f'{REPO}/issues/12/comments':
            if self.comment_answer == 201:
                self.comments.append(record(fields['body']))
            return self.comment_answer, {}
        return 404, {'message': 'Not Found'}


class RequestTests(unittest.TestCase):

    def setUp(self):
        self.module = load()

    def run_script(self, github, *argv):
        self.module.run_gh = github
        output, error = io.StringIO(), io.StringIO()
        with redirect_stdout(output), redirect_stderr(error):
            code = self.module.main(list(argv) + ['12'])
        return code, output.getvalue(), error.getvalue()

    def asked(self, github):
        return [call for call in github.posts() if call[1].endswith('/copilot-code-review')]

    # A pull request that changes code is asked for once, through
    # GitHub's own endpoint, and a second run, which sees the request in
    # the timeline as GitHub shows it, asks nothing. Asking another way,
    # asking twice, or not asking fails this test.
    def test_a_code_pull_request_is_asked_for_once(self):
        github = FakeGitHub(files=[file('README.md'), file('Brickson/App.swift')])
        code, output, _ = self.run_script(github)
        self.assertEqual(code, 0)
        self.assertEqual(github.posts(), [('POST', f'{REPO}/pulls/12/copilot-code-review', {})])
        self.assertIn('is requested', output)
        code, output, _ = self.run_script(github)
        self.assertEqual(code, 0)
        self.assertEqual(len(github.posts()), 1)
        self.assertIn('already requested', output)

    # Anything that is not a document is code: scripts, workflows,
    # settings, the website, the String Catalog. Treating any of them as a
    # document fails this test.
    def test_every_file_that_is_not_a_document_is_code(self):
        for name in ('scripts/test.sh', '.github/workflows/tests.yml', '.claude/settings.json',
                     'site/privacy/index.html', 'Brickson/Localizable.xcstrings', 'project.yml',
                     'docs.md.swift', 'Brickson/docs/Notes.swift'):
            with self.subTest(name=name):
                github = FakeGitHub(files=[file('docs/HANDOFF.md'), file(name)])
                self.assertEqual(self.run_script(github)[0], 0)
                self.assertEqual(len(self.asked(github)), 1)

    # A pull request that changes only documents gets no request (the
    # rule since 2026-11-08). Asking for one fails this test.
    def test_a_documents_only_pull_request_is_not_asked_for(self):
        github = FakeGitHub(files=[file('AGENTS.md'), file('docs/log/2026-12-19-x.md'),
                                   file('docs/log/ui-test-evidence/shot.png'),
                                   file('.github/skills/code-review/SKILL.md')])
        code, output, _ = self.run_script(github)
        self.assertEqual(code, 0)
        self.assertEqual(github.posts(), [])
        self.assertIn('changes only documents', output)

    # A file renamed into docs/ from somewhere else took code away, so it
    # is code. Reading only the new name fails this test.
    def test_a_code_file_renamed_into_the_documents_is_code(self):
        github = FakeGitHub(files=[file('docs/old.swift', previous='Brickson/Old.swift')])
        self.run_script(github)
        self.assertEqual(len(self.asked(github)), 1)

    # Every page of files is read, and a list GitHub cuts short counts as
    # code. Reading only the first page, or trusting a short list, fails
    # this test.
    def test_every_page_of_files_is_read(self):
        documents = [file(f'docs/page-{index}.md') for index in range(100)]
        github = FakeGitHub(files=documents + [file('Brickson/App.swift')])
        self.run_script(github)
        self.assertEqual(len(self.asked(github)), 1)
        github = FakeGitHub(files=documents, changed=150)
        self.run_script(github)
        self.assertEqual(len(self.asked(github)), 1)
        github = FakeGitHub(files=documents)
        self.run_script(github)
        self.assertEqual(self.asked(github), [])

    # A pull request Copilot was already asked to review, or has
    # reviewed, is not asked for again, on any page of its timeline.
    # Skipping the timeline, or reading only its first page, fails this
    # test.
    def test_a_pull_request_already_asked_for_is_not_asked_again(self):
        filler = [{'event': 'commented', 'user': {'login': 'someone'}}] * 100
        for timeline in ([requested()], [reviewed()], filler + [requested()],
                         [requested('copilot-pull-request-reviewer[bot]')],
                         [reviewed('copilot-pull-request-reviewer[bot]')]):
            with self.subTest(events=len(timeline)):
                github = FakeGitHub(timeline=timeline)
                code, output, _ = self.run_script(github)
                self.assertEqual(code, 0)
                self.assertEqual(github.posts(), [])
                self.assertIn('already', output)

    # A history is read past GitHub's 3,000-file limit, and one longer
    # than the script reads whole cannot show that Copilot was never
    # asked, so nothing is asked and --check cannot pass; an answer found
    # in what was read still counts. Stopping at 3,000 events, or asking
    # on a history cut short, fails this test.
    def test_nothing_is_asked_on_a_history_cut_short(self):
        filler = [{'event': 'commented', 'user': {'login': 'someone'}}] * 3100
        github = FakeGitHub(timeline=filler + [requested()])
        self.assertEqual(self.run_script(github)[0], 0)
        self.assertEqual(github.posts(), [])
        self.module.HISTORY_PAGES = 2
        talk = [record(body='hello')] * 200
        for argv, expected in (((), 1), (('--check',), 4)):
            for case in (dict(timeline=filler[:200] + [requested()]),
                         dict(comments=talk + [record()])):
                with self.subTest(argv=argv, case=sorted(case)):
                    github = FakeGitHub(**case)
                    code, _, error = self.run_script(github, *argv)
                    self.assertEqual(code, expected)
                    self.assertEqual(github.posts(), [])
                    self.assertIn('too long to be sure', error)
        github = FakeGitHub(timeline=[requested()] + filler[:300])
        self.assertEqual(self.run_script(github)[0], 0)
        self.assertEqual(github.posts(), [])

    # Only Copilot counts: a person asked to review, or a name that only
    # contains "copilot", is not Copilot. Matching loosely fails this
    # test.
    def test_only_copilot_counts_as_asked(self):
        for timeline in ([requested('MiddleAgedBanana')], [requested('copilot-fan')],
                         [reviewed('not-copilot')], [{'event': 'review_requested'}],
                         [{'event': 'review_requested', 'requested_team': {'slug': 'copilot'}}],
                         ['not an event']):
            with self.subTest(timeline=timeline):
                github = FakeGitHub(timeline=timeline)
                self.run_script(github)
                self.assertEqual(len(self.asked(github)), 1)

    # When GitHub declines (no credits left, say), the script records it
    # on the pull request, once, and the next run asks nothing. Not
    # recording it, or asking again after it, fails this test.
    def test_a_declined_request_is_recorded_and_never_asked_again(self):
        github = FakeGitHub(answer=(422, {'message': 'Validation Failed',
                                          'failure_reason': 'QUOTA_EXCEEDED'}))
        code, output, _ = self.run_script(github)
        self.assertEqual(code, 3)
        self.assertIn('QUOTA_EXCEEDED', output)
        self.assertEqual(len(self.asked(github)), 1)
        comments = [call for call in github.posts() if call[1].endswith('/issues/12/comments')]
        self.assertEqual(len(comments), 1)
        body = comments[0][2]['body']
        self.assertIn(self.module.MARKER, body)
        self.assertIn('`QUOTA_EXCEEDED` (HTTP 422)', body)
        code, output, _ = self.run_script(github)
        self.assertEqual(code, 0)
        self.assertEqual(len(self.asked(github)), 1)
        self.assertIn('declined', output)
        flagged = FakeGitHub(answer=(403, {'failure_reason': 'ACTOR_FLAGGED'}))
        self.assertEqual(self.run_script(flagged)[0], 3)
        self.assertEqual(len(flagged.posts()), 2)

    # Anyone can comment on a public pull request, so only the script's
    # own record, word for word, left by the owner or someone the
    # repository lets write, stops the request. Trusting the marker alone,
    # a quote of the record, a bot, or a commenter who cannot write fails
    # this test.
    def test_only_the_scripts_own_record_from_a_writer_counts(self):
        exact = record()['body']
        marker = self.module.MARKER
        for comment in (record(association='NONE'), record(association='CONTRIBUTOR'),
                        record(association='FIRST_TIME_CONTRIBUTOR'), record(kind='Bot'),
                        record(body=marker), record(body='quoting ' + exact),
                        record(body='> ' + exact.replace('\n', '\n> ')),
                        record(body=exact.replace('QUOTA_EXCEEDED', 'quota <b>')),
                        {'body': exact, 'user': 'someone', 'author_association': 'OWNER'},
                        'not a comment'):
            with self.subTest(comment=str(comment)[:40]):
                github = FakeGitHub(comments=[comment])
                self.run_script(github)
                self.assertEqual(len(self.asked(github)), 1)
        for comment in (record(), record(association='COLLABORATOR'),
                        record(association='MEMBER'),
                        record(body=exact.replace('\n', '\r\n'))):
            with self.subTest(association=comment['author_association']):
                github = FakeGitHub(comments=[comment])
                self.assertEqual(self.run_script(github)[0], 0)
                self.assertEqual(github.posts(), [])

    # Only GitHub's own kind of reason (capitals and underscores) counts
    # as a decline, and only such a reason is written into a comment; a
    # bad review effort is the script's own mistake. Recording any other
    # answer as a decline fails this test.
    def test_only_a_plain_reason_counts_as_a_decline(self):
        for reason in ('quota <b>', 'A' * 65, 5, None, 'INVALID_REVIEW_EFFORT'):
            with self.subTest(reason=reason):
                github = FakeGitHub(answer=(422, {'failure_reason': reason}))
                code, _, error = self.run_script(github)
                self.assertEqual(code, 1)
                self.assertEqual(len(github.posts()), 1)
                self.assertIn('nothing was spent', error)

    # A pending request (409), too many requests (429), a token without
    # the right (403 with no reason) and an unknown refusal spend nothing
    # and record nothing, so a later run can ask. Recording them as
    # declined fails this test.
    def test_a_failure_that_spent_nothing_is_not_recorded(self):
        github = FakeGitHub(answer=(409, {'message': 'pending'}))
        self.assertEqual(self.run_script(github)[0], 0)
        self.assertEqual(len(github.posts()), 1)
        for answer in [(429, {'failure_reason': 'RATE_LIMITED'}),
                       (403, {'message': 'Resource not accessible'}), (404, None)]:
            with self.subTest(status=answer[0]):
                github = FakeGitHub(answer=answer)
                code, _, error = self.run_script(github)
                self.assertEqual(code, 1)
                self.assertEqual(len(github.posts()), 1)
                self.assertIn('nothing was spent', error)

    # A declined request whose comment cannot be left is said, --check
    # still finds it owed, and running the script again asks once more
    # (a decline spends nothing) and records the answer. Saying nothing,
    # or leaving no way to record it, fails this test.
    def test_a_comment_that_cannot_be_left_is_said_and_mended(self):
        github = FakeGitHub(answer=(422, {'failure_reason': 'NOT_ELIGIBLE'}), comment_answer=403)
        code, _, error = self.run_script(github)
        self.assertEqual(code, 3)
        self.assertIn('could not be left', error)
        self.assertIn('run this again later', error)
        self.assertEqual(self.run_script(github, '--check')[0], 1)
        github.comment_answer = 201
        self.assertEqual(self.run_script(github)[0], 3)
        self.assertEqual(len(self.asked(github)), 2)
        self.assertEqual(self.run_script(github, '--check')[0], 0)
        self.assertEqual(self.run_script(github)[0], 0)
        self.assertEqual(len(self.asked(github)), 2)
        unreachable = FakeGitHub(answer=(422, {'failure_reason': 'NOT_ELIGIBLE'}),
                                 broken={f'POST {REPO}/issues/12/comments'})
        code, output, error = self.run_script(unreachable)
        self.assertEqual(code, 3)
        self.assertIn('NOT_ELIGIBLE', output)
        self.assertIn('not known whether the comment that records it was left '
                      '(gh gave no HTTP status', error)
        self.assertNotIn('Nothing was requested', error)

    # A request or record whose answer was lost, or was GitHub's own
    # failure (5xx), may have been taken: it is said to be unknown, never
    # "nothing was requested", and running the script again reads the
    # history first, so a request GitHub took is not asked for twice.
    # Claiming nothing was requested, or asking again over a request that
    # shows, fails this test.
    def test_an_answer_that_never_came_is_called_unknown(self):
        for answer in [(500, None), (502, None), (503, None)]:
            with self.subTest(status=answer[0]):
                github = FakeGitHub(answer=answer)
                code, _, error = self.run_script(github)
                self.assertEqual(code, 1)
                self.assertIn('not known whether GitHub took the request', error)
                self.assertIn(f'HTTP {answer[0]}', error)
                self.assertNotIn('nothing was spent', error)
                self.assertEqual(github.comments, [])
        github = FakeGitHub(lost={f'POST {REPO}/pulls/12/copilot-code-review'})
        code, _, error = self.run_script(github)
        self.assertEqual(code, 1)
        self.assertIn('not known whether GitHub took the request', error)
        self.assertIn('connection reset', error)
        self.assertNotIn('Nothing was requested', error)
        self.assertEqual(self.run_script(github, '--check')[0], 0)
        self.assertEqual(self.run_script(github)[0], 0)
        self.assertEqual(len(self.asked(github)), 1)
        github = FakeGitHub(answer=(422, {'failure_reason': 'NOT_ELIGIBLE'}),
                            lost={f'POST {REPO}/issues/12/comments'})
        code, _, error = self.run_script(github)
        self.assertEqual(code, 3)
        self.assertIn('not known whether the comment that records it was left', error)
        self.assertNotIn('could not be left', error)
        self.assertEqual(self.run_script(github, '--check')[0], 0)
        self.assertEqual(self.run_script(github)[0], 0)
        self.assertEqual(len(self.asked(github)), 1)
        github = FakeGitHub(answer=(422, {'failure_reason': 'NOT_ELIGIBLE'}), comment_answer=502)
        code, _, error = self.run_script(github)
        self.assertEqual(code, 3)
        self.assertIn('not known whether the comment that records it was left (HTTP 502)', error)

    # A closed pull request is never asked for, and nothing is asked when
    # GitHub cannot be read. Asking anyway fails this test.
    def test_nothing_is_asked_when_the_pull_request_cannot_be_read(self):
        cases = [FakeGitHub(state='closed'),
                 FakeGitHub(broken={f'{REPO}/pulls/12/files'}),
                 FakeGitHub(broken={f'{REPO}/issues/12/timeline'}),
                 FakeGitHub(broken={f'{REPO}/issues/12/comments'}),
                 FakeGitHub(broken={f'{REPO}/pulls/12'})]
        for github in cases:
            with self.subTest(calls=len(cases)):
                code, _, error = self.run_script(github)
                self.assertEqual(code, 1)
                self.assertEqual(github.posts(), [])
                self.assertIn('Nothing was requested', error)

    # --check asks nothing, exits 1 only while a request is owed (a code
    # pull request never asked for), and 4 when GitHub cannot be read, so
    # a read failure is never reported as a missed request. Asking from
    # --check, passing a pull request that is owed one, or mixing the two
    # failures fails this test.
    def test_check_fails_only_while_a_request_is_owed(self):
        cases = [(FakeGitHub(), 1),
                 (FakeGitHub(state='closed'), 1),
                 (FakeGitHub(files=[file('docs/a.md')]), 0),
                 (FakeGitHub(timeline=[requested()]), 0),
                 (FakeGitHub(comments=[record()]), 0),
                 (FakeGitHub(broken={f'{REPO}/issues/12/timeline'}), 4),
                 (FakeGitHub(broken={f'{REPO}/pulls/12'}), 4)]
        for github, expected in cases:
            with self.subTest(expected=expected):
                code, output, _ = self.run_script(github, '--check')
                self.assertEqual(code, expected)
                self.assertEqual(github.posts(), [])
        _, output, _ = self.run_script(FakeGitHub(), '--check')
        self.assertIn('python3 scripts/request-copilot-review.py 12', output)

    # A command line that names no pull request, or something else, is
    # refused before anything is read.
    def test_a_wrong_command_line_reads_nothing(self):
        for argv in ([], ['twelve'], ['0'], ['-3'], ['12', '13'], ['1e3']):
            with self.subTest(argv=argv):
                github = FakeGitHub()
                self.module.run_gh = github
                with redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()):
                    with self.assertRaises(SystemExit) as raised:
                        self.module.main(argv)
                self.assertEqual(raised.exception.code, 2)
                self.assertEqual(github.calls, [])


class ProgramTests(unittest.TestCase):
    """The script as an agent runs it, with a stand-in `gh` first on the
    path: it gets `gh api --include` with no terminal, even when the
    script has one, and its exit status says what happened."""

    FAKE = '''import json, os, sys
with open(os.environ['FAKE_GH_LOG'], 'a') as log:
    log.write(json.dumps({'argv': sys.argv[1:], 'tty': os.isatty(0)}) + '\\n')
answers = json.loads(os.environ['FAKE_GH_ANSWERS'])
path = sys.argv[7].split('?')[0]
page = sys.argv[7].split('page=')[-1] if 'page=' in sys.argv[7] else '1'
status, body = answers.get(sys.argv[6] + ' ' + path, [404, {}])
if isinstance(body, list) and page != '1':
    body = []
print('HTTP/1.1 %d X\\r\\nA: b\\r\\n\\r\\n%s' % (status, json.dumps(body)))
sys.exit(0 if status < 400 else 1)
'''

    def run_program(self, answers, *argv):
        with tempfile.TemporaryDirectory() as folder:
            # A shell launcher, so an interpreter or folder whose path has
            # a space in it still runs.
            (Path(folder) / 'fake-gh.py').write_text(self.FAKE)
            fake = Path(folder) / 'gh'
            fake.write_text('#!/bin/sh\nexec %s %s "$@"\n' % (
                shlex.quote(sys.executable), shlex.quote(str(Path(folder) / 'fake-gh.py'))))
            fake.chmod(fake.stat().st_mode | stat.S_IEXEC)
            log = Path(folder) / 'log'
            env = dict(os.environ, PATH=folder + os.pathsep + os.environ.get('PATH', ''),
                       FAKE_GH_LOG=str(log), FAKE_GH_ANSWERS=json.dumps(answers))
            # The script itself runs on a terminal of its own, as on an
            # agent's machine, so `gh` would inherit one unless the script
            # takes it away: CI has no terminal to give it.
            terminal, script_side = pty.openpty()
            try:
                done = subprocess.run([sys.executable, str(SCRIPT)] + list(argv) + ['12'],
                                      stdin=script_side, capture_output=True, text=True,
                                      env=env, timeout=60)
            finally:
                os.close(script_side)
                os.close(terminal)
            calls = [json.loads(line) for line in log.read_text().splitlines()] \
                if log.exists() else []
        return done.returncode, done.stdout + done.stderr, calls

    def answers(self, answer):
        return {f'GET {REPO}/pulls/12': [200, {'state': 'open', 'changed_files': 1}],
                f'GET {REPO}/pulls/12/files': [200, [{'filename': 'Brickson/App.swift'}]],
                f'GET {REPO}/issues/12/timeline': [200, []],
                f'GET {REPO}/issues/12/comments': [200, []],
                f'POST {REPO}/pulls/12/copilot-code-review': answer,
                f'POST {REPO}/issues/12/comments': [201, {}]}

    def test_the_program_asks_through_gh_with_no_terminal(self):
        code, output, calls = self.run_program(self.answers([201, {'state': 'PENDING'}]))
        self.assertEqual(code, 0, output)
        self.assertTrue(all(call['argv'][:4] == ['api', '--hostname', 'github.com', '--include']
                            for call in calls))
        self.assertFalse(any(call['tty'] for call in calls))
        self.assertEqual([call['argv'][5:7] for call in calls if call['argv'][5] == 'POST'],
                         [['POST', f'{REPO}/pulls/12/copilot-code-review']])

    def test_the_exit_status_says_what_happened(self):
        self.assertEqual(self.run_program(self.answers([201, {}]), '--check')[0], 1)
        self.assertEqual(self.run_program(self.answers([422, {'failure_reason': 'NO_QUOTA'}]))[0], 3)
        self.assertEqual(self.run_program(self.answers([503, {}]))[0], 1)
        unreadable = dict(self.answers([201, {}]))
        unreadable[f'GET {REPO}/issues/12/timeline'] = [502, {}]
        self.assertEqual(self.run_program(unreadable, '--check')[0], 4)


class RuleTests(unittest.TestCase):
    """The places that make agents run the script keep saying so."""

    # AGENTS.md names the script as the one way to ask, the verifier runs
    # --check before a pull request is called ready, the pull request
    # template asks about it, and CI runs this suite. Dropping any of
    # them fails this test.
    def test_every_agent_is_told_to_ask_and_a_miss_is_caught(self):
        def says(path, text):
            self.assertTrue(text in (ROOT / path).read_text(), f'{path} must say {text!r}')

        says('AGENTS.md', 'python3 scripts/request-copilot-review.py <number>')
        self.assertFalse('`request_copilot_review`' in (ROOT / 'AGENTS.md').read_text(),
                         'AGENTS.md still names the GitHub tool as the way to ask')
        says('.claude/agents/verifier.md', 'python3 scripts/request-copilot-review.py --check')
        says('.github/pull_request_template.md', 'python3 scripts/request-copilot-review.py')
        self.assertRegex((ROOT / 'scripts' / 'test.sh').read_text(),
                         r'(?m)^    /usr/bin/python3 scripts/test-copilot-review\.py '
                         r'\|\| failed\+=\(scripts/test-copilot-review\.py\)$')

if __name__ == '__main__':
    unittest.main()
