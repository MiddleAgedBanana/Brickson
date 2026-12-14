#!/usr/bin/env python3
"""Check that the documents' cross-references resolve.

Run with python3 scripts/test-docs.py; standard library only. scripts/test.sh
checks runs it, and CI runs that on every pull request.

Two kinds of reference are checked:

- A section cited by title, such as docs/DECISIONS.md, "Orientations" or
  AGENTS.md, *Gotchas*, must be a heading or a bold lead-in
  (**Title.** at the start of a line or list item) in the cited file. A
  title after a comma or an arrow, as in docs/DECISIONS.md, "iPhone Duo",
  *The fold*, must name a part of a title before it or a section beside
  one; a title after "and" is checked as the title before it was, so
  ASO.md, *Screenshots* and *Subtitle* names two sections. Words in
  quote marks after a file name and a comma are a title, whatever letter
  they start with, unless QUOTATIONS lists them as a quotation. In the files
  reviewers read as instructions, a bare *Title* must also name a section
  somewhere in the repository.
- A relative Markdown link, such as [handoff](docs/HANDOFF.md#verification),
  must point to a file that exists, and its #anchor to a heading in it.
  Reference-link definitions are checked too, covering full, collapsed and
  shortcut references without requiring their labels to be repeated inline.

Renaming a section or moving a file without updating what cites it fails
here, which is how reviewers were twice sent to sections that did not exist.

It also checks the start of AGENTS.md. Codex reads only its first 32 KiB by
default, so the sections listed in CODEX_MUST_READ must open the file, in
that order, after an introduction that names project_doc_max_bytes, and
end within that limit; and the whole file must fit within it too.

It also checks docs/DECISIONS-INDEX.md, which AGENTS.md sends every agent
to before it decides anything: each ## and ### decision in
docs/DECISIONS.md has exactly one line, in the index or in
DECISION_INDEX_ARCHIVE, where lines move once the index would pass
DECISION_INDEX_LIMIT; every line and every see "Title" names a decision
that exists; the index names its archive once the archive holds a line;
and AGENTS.md's opening and start of a session send every agent to the
index within the bytes every agent reads.
"""
from functools import cache
from pathlib import Path
from urllib.parse import unquote, urlsplit
import os
import re
import subprocess
import unittest
import tempfile
import string
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]

# Dated research and old snapshots are kept as written; what they cite may
# have moved since (docs/archive/README.md, docs/recon/README.md).
EXCLUDED = ('docs/archive/', 'docs/recon/', '.claude/worktrees/',
            # This file's own tests cite sections that must not exist.
            'scripts/test-docs.py')

# Files whose bare *Title* names a section: the reviewers' instructions
# (AGENTS.md, "Code Review Rules") and the agent definitions.
INSTRUCTION_FILES = ('AGENTS.md', 'CLAUDE.md', '.github/copilot-instructions.md')
INSTRUCTION_DIRS = ('.github/skills/', '.claude/agents/')

# Cited sections that are deliberately not in this repository. Each entry
# says why; anything else that does not resolve is a failure.
EXTERNAL = {
    # PORTING.md sends porters to sections of the reference app's HANDOFF.
    ('docs/PORTING.md', 'docs/HANDOFF.md', 'Decided but NOT built'),
    ('docs/PORTING.md', 'docs/HANDOFF.md', 'Known limits and issues'),
}

# Words in quote marks after a file name that quote it rather than name a
# section. Each must still appear, word for word, in the cited file.
QUOTATIONS = {
    ('BricksonTests/Layout/WordFitTests.swift', 'AGENTS.md',
     'drop a decorative icon before shrinking words'),
    ('BricksonTests/Layout/WordFitTests.swift', 'AGENTS.md',
     'never render below their default size'),
    # Known gaps items have no titles; this one is cited by its first words.
    ('docs/DECISIONS.md', 'docs/HANDOFF.md',
     "Chains of activations through Settings' screens"),
}

# Codex reads only the first 32 KiB of the AGENTS.md files on its path by
# default and drops the rest with nothing but a log line (OpenAI, "Custom
# instructions with AGENTS.md": project_doc_max_bytes). These sections of AGENTS.md come
# first, in this order, and end within that limit (docs/DECISIONS.md,
# "AGENTS.md puts first what Codex reads").
CODEX_READ_LIMIT = 32 * 1024
CODEX_MUST_READ = (
    "What this is and what's at stake",
    'Non-negotiable invariants',
    'The privacy policy is a promise',
    'Layout on every device and window',
    "Apple's current frameworks first",
    'Design rules for dwell, switch and pointer input',
    'Code Review Rules',
    'Workflow rules',
    'Working with the owner',
)

SOURCE_SUFFIXES = {'.md', '.swift', '.yml', '.yaml', '.sh', '.py', '.json'}

MARKDOWN_FILE = r'(?:[\w.-]+/)*[\w.-]+\.md'
CITATION = re.compile(
    r'`?(?P<path>' + MARKDOWN_FILE + r')`?'     # a Markdown file name
    r'\s*(?P<separator>,|→|->)?\s*'           # a comma or an arrow, or nothing
    r'(?:"(?P<quoted>[^"\n]{2,120})"'          # "Title"
    r'|(?<![*\w])\*(?P<italic>[^*\n]{2,120})\*(?![*\w]))')  # or *Title*
# A further title after a cited one: , *The fold* or and "Home".
FOLLOWING = re.compile(
    r'(?=\s*(?:,|→|->|and\s))\s*(?:,|→|->)?\s*(?P<and>and\s+)?'
    r'(?:"(?P<quoted>[^"\n]{2,120})"'
    r'|(?<![*\w])\*(?P<italic>[^*\n]{2,120})\*(?![*\w]))')
BARE_ITALIC = re.compile(r'(?<![*\w`])\*(?P<title>[A-Z][^*\n]{1,120}?)\*(?![*\w])')
REFERENCE_LINK = re.compile(
    r'^ {0,3}\[(?!\^)(?:\\.|[^\[\]\\\n])+\]:[ \t]*(?:\n[ \t]*)?'
    r'(?P<target><[^>\n]*>|[^\s<>]+)'
    r'(?:[ \t]+(?:"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|\((?:\\.|[^)\\\n])*\)))?[ \t]*$', re.M)
HEADING = re.compile(r'^ {0,3}(?P<marks>#{1,6})\s+(?P<title>.+?)\s*#*\s*$', re.M)
LEAD_IN = re.compile(r'^\s*(?:[-*]\s+|\d+\.\s+)?\*\*(?P<title>[^*\n]+?)\*\*', re.M)
def without_fenced_code(text):
    output, fence = [], None
    for line in text.splitlines(keepends=True):
        if fence:
            if re.fullmatch(r' {0,3}' + re.escape(fence[0]) + '{' + str(len(fence)) + r',}[ \t]*[\r\n]*', line):
                fence = None
            output.append('\n')
            continue
        opening = re.match(r' {0,3}(`{3,}|~{3,})(.*)', line)
        if opening and not (opening[1][0] == '`' and '`' in opening[2]):
            fence = opening[1]
            output.append('\n')
        else:
            output.append(line)
    return ''.join(output)


def without_code_spans(text, for_citations=False):
    """Blank out code spans. For citations, keep a file name without its
    code marks, and keep a span of words that cannot start or end a
    citation (no quote mark, asterisk or file name) as it is, so
    "`main` ruleset" is read as a title."""
    output, index = [], 0
    while index < len(text):
        opening = re.search(r'`+', text[index:])
        if not opening:
            output.append(text[index:])
            break
        start, end = index + opening.start(), index + opening.end()
        output.append(text[index:start])
        backslashes = len(text[:start]) - len(text[:start].rstrip('\\'))
        if backslashes % 2:
            output.append(text[start:end])
            index = end
            continue
        closing = re.search(r'(?<!`)`{' + str(end - start) + r'}(?!`)', text[end:])
        if closing:
            stop = end + closing.end()
            content = text[end:end + closing.start()]
            if for_citations and re.fullmatch(MARKDOWN_FILE, content):
                output.append(content)
            elif for_citations and not re.search(r'["*]|\.md', content):
                output.append(text[start:stop])
            else:
                output.append(re.sub(r'[^\n]', ' ', text[start:stop]))
            index = stop
        else:
            output.append(text[start:end])
            index = end
    return ''.join(output)


def tracked_files(root=ROOT):
    """Every file the checks read: the repository's own files under root,
    committed or new, minus the excluded folders. Files git ignores are not
    the repository's: a bridge job's brief under build/ may cite a section
    that does not exist yet, and Apple's exported skills sit in an ignored
    folder, so neither is read."""
    listed = subprocess.run(['git', '-C', str(root), 'ls-files', '-z', '--cached', '--others',
                             '--exclude-standard'], capture_output=True, check=True).stdout
    files = []
    for path in sorted({root / os.fsdecode(name) for name in listed.split(b'\0') if name}):
        relative = path.relative_to(root).as_posix()
        if (path.is_file() and path.suffix in SOURCE_SUFFIXES
                and not relative.startswith(EXCLUDED)
                and not any(part.startswith('.') and part not in ('.github', '.claude')
                            for part in path.relative_to(root).parts)
                and '.xcodeproj/' not in relative and 'DerivedData/' not in relative):
            files.append(path)
    return files


def joined(text, suffix):
    """Join wrapped lines (and their comment markers) so a citation split
    across two lines reads as one."""
    if suffix == '.md':
        text = re.sub(r'^(?: {0,3}>[ \t]?)+', '', text, flags=re.M)
        text = without_code_spans(without_indented_code(without_fenced_code(text)),
                                  for_citations=True)
        return re.sub(r'\s*\n\s*(?:>\s*)?', ' ', text)
    return re.sub(r'\s*\n\s*(?:///?|#|\*)?\s*', ' ', text)


def normalize(title):
    """Compare titles without case, emphasis, code marks or end punctuation."""
    title = re.sub(r'[`*_]', '', title)
    title = re.sub(r'\s+', ' ', title).strip()
    return title.rstrip('.:;,').strip().lower()


def headings(text):
    """ATX and Setext headings in document order, outside fenced code, as
    (level, title, line number)."""
    paragraph = []
    for number, line in enumerate(without_fenced_code(text).splitlines()):
        heading = HEADING.fullmatch(line)
        if heading:
            yield len(heading['marks']), heading['title'], number
            paragraph = []
        elif re.fullmatch(r' {0,3}(?:=+|-+)[ \t]*', line):
            if paragraph:
                yield 1 if '=' in line else 2, ' '.join(paragraph), number
            paragraph = []
        elif (not line.strip() or re.match(r' {0,3}(?:>|[-+*]\s|\d+[.)]\s)', line)
              or (not paragraph and line.startswith(('    ', '\t')))):
            paragraph = []
        else:
            paragraph.append(line.strip())


def heading_titles(text):
    for _, title, _ in headings(text):
        yield title


def aliases(title, lead_in):
    """A title and the shorter forms it is cited by."""
    title = normalize(title)
    titles = {title}
    # A lead-in such as "Open: fewer than three everyday categories." is
    # cited by its label or by the words after it.
    label, colon, words = title.partition(': ')
    if lead_in and colon:
        titles |= {label, words}
    # A heading such as "GitHub reviews and updates (2026-10-10)" is cited
    # without its date.
    titles |= {re.sub(r'\s*\([^)]*\)$', '', t) for t in titles}
    # A numbered heading such as "3. Build" is cited as "Build".
    titles |= {re.sub(r'^\d+\.\s+', '', t) for t in titles}
    return titles


LEAD_IN_LEVEL = 7  # below every heading


@cache  # each citation reads its file's outline; callers never change it
def outline(text):
    """Every heading and bold lead-in in document order, as (titles, level,
    parent): parent is the index of the nearest heading above it of a
    higher level, and a lead-in ranks below every heading."""
    text = without_fenced_code(text)
    found = [(number, level, title) for level, title, number in headings(text)]
    found += [(number, LEAD_IN_LEVEL, lead_in['title'])
              for number, line in enumerate(text.splitlines())
              if (lead_in := LEAD_IN.match(line))]
    nodes, open_headings = [], []
    for _, level, title in sorted(found, key=lambda entry: entry[:2]):
        while open_headings and nodes[open_headings[-1]][1] >= level:
            open_headings.pop()
        parent = open_headings[-1] if open_headings else None
        nodes.append((aliases(title, level == LEAD_IN_LEVEL), level, parent))
        if level != LEAD_IN_LEVEL:
            open_headings.append(len(nodes) - 1)
    return nodes


def sections(text):
    """The titles a file offers: its headings and its bold lead-ins."""
    return set().union(*(titles for titles, _, _ in outline(text)))


def part_of_or_beside(nodes, outer, inner):
    """Whether node inner sits inside node outer, or beside it under the
    same parent."""
    parent = nodes[inner][2]
    if parent == nodes[outer][2]:
        return True
    while parent is not None:
        if parent == outer:
            return True
        parent = nodes[parent][2]
    return False


def slug(title):
    """GitHub's anchor for a heading."""
    title = re.sub(r'[`*_]', '', title).strip().lower()
    return re.sub(r'[^\w\- ]', '', title).replace(' ', '-')


def heading_anchors(text):
    anchors = set()
    for title in heading_titles(text):
        base = slug(title)
        anchor, number = base, 0
        while anchor in anchors:
            number += 1
            anchor = f'{base}-{number}'
        anchors.add(anchor)
    return anchors


def resolve(citing, cited):
    """The file a citation names: from the repository root, else beside the
    citing file, else in docs/ (a bare DECISIONS.md means docs/DECISIONS.md)."""
    for candidate in (ROOT / cited, citing.parent / cited, ROOT / 'docs' / cited):
        if candidate.is_file():
            return candidate
    return None


def is_instruction_file(relative):
    return relative in INSTRUCTION_FILES or relative.startswith(INSTRUCTION_DIRS)


def is_title(words, separated=True):
    """Whether words in quote marks or italics after a file name are a
    title. A title starts with a letter, a digit or code, which leaves out
    what CITATION finds between quote marks around file names in code, as in
    ("docs/HANDOFF.md", "README.md"), owner notes such as *(R0)*, and file
    names. Without a comma or an arrow before it, as when a comment line
    runs into the string after it, only a capital marks a title."""
    if re.fullmatch(MARKDOWN_FILE, words):
        return False
    return words[:1].isupper() or (separated and re.match(r'[\w`]', words) is not None)


def cited_titles(flat, match):
    """The titles a citation names, in order, as (title, quoted, after and),
    and where the last one ends."""
    titles = [(match['quoted'] or match['italic'], match['italic'] is None, False)]
    end = match.end()
    while (following := FOLLOWING.match(flat, end)) is not None:
        if not is_title(following['quoted'] or following['italic']):
            break
        # *Closures* (docs/LESSONS.md) names a section of its own file.
        if re.match(r'\s*\(\s*`?' + MARKDOWN_FILE, flat[following.end():]):
            break
        titles.append((following['quoted'] or following['italic'],
                       following['italic'] is None, following['and'] is not None))
        end = following.end()
    return titles, end


def broken_titles(path, cited, titles, used):
    """Each title of one citation that the cited file does not have."""
    relative = path.relative_to(ROOT).as_posix()
    target = resolve(path, cited)
    text = target.read_text() if target else ''
    nodes = outline(text)
    problems, earlier, previous = [], [], None
    # What a title must be part of or beside: every section named before
    # it, or, after "and", what the title before it had to be.
    context, beside = [], None
    for title, quoted, after_and in titles:
        if not after_and:
            context, beside = list(earlier), previous
        key = (relative, cited, title)
        if key in EXTERNAL:
            used.add(key)
            continue
        if target is None:
            problems.append(f'{relative}: cites {cited}, which does not exist')
            break
        if quoted and key in QUOTATIONS:
            used.add(key)
            if ' '.join(title.split()) not in ' '.join(text.split()):
                problems.append(f'{relative}: {cited} does not contain the words "{title}"')
            continue
        found = [index for index, node in enumerate(nodes) if normalize(title) in node[0]]
        # Only the places a title fits may hold the titles after it.
        fitting = [inner for inner in found if not context or any(
            part_of_or_beside(nodes, outer, inner) for outer in context)]
        if not found:
            problems.append(f'{relative}: {cited} has no section "{title}"')
        elif not fitting:
            problems.append(f'{relative}: {cited} has a section "{title}", '
                            f'but not in or beside "{beside}"')
        if fitting:
            earlier += fitting
            previous = title
    return problems


def broken_citations(path, text, all_sections, used=None):
    """Each cited section that does not exist, as a readable message. Each
    EXTERNAL or QUOTATIONS entry the text uses is added to used."""
    relative = path.relative_to(ROOT).as_posix()
    flat = joined(text, path.suffix)
    used = set() if used is None else used
    problems = []
    cited_spans = []
    for match in CITATION.finditer(flat):
        if match['italic'] is None and not is_title(match['quoted'],
                                                     match['separator'] is not None):
            continue  # quote marks around a file name, not a title
        titles, end = cited_titles(flat, match)
        cited_spans.append((match.start(), end))
        problems += broken_titles(path, match['path'], titles, used)
    if path.suffix == '.md' and is_instruction_file(relative):
        for match in BARE_ITALIC.finditer(flat):
            inside = any(start <= match.start() < end for start, end in cited_spans)
            if not inside and normalize(match['title']) not in all_sections:
                problems.append(f'{relative}: no file has a section "{match["title"]}"')
    return problems


def without_indented_code(text):
    """Skip four-space/tab code blocks without hiding paragraph continuations."""
    output = []
    paragraph = False
    code = False
    container_indent = 0
    for line in text.splitlines(keepends=True):
        expanded = line.expandtabs(4)
        indent = len(expanded) - len(expanded.lstrip(' '))
        item = re.match(r' {0,3}(?:[-*+] |\d+[.)] ) *', expanded)
        if item:
            container_indent = item.end()
        elif line.strip() and indent < container_indent:
            container_indent = 0
        if not line.strip():
            paragraph = False
            output.append(line)
        elif indent >= container_indent + 4 and (code or not paragraph):
            code = True
            output.append('\n')
        else:
            code = False
            output.append(line)
            paragraph = not bool(re.match(r' {0,3}#{1,6} ', line))
    return ''.join(output)


def inline_link_starts(text):
    """Find destinations after labels with balanced or escaped brackets."""
    stack, index = [], 0
    while index < len(text):
        char = text[index]
        if char == '\\' and index + 1 < len(text) and text[index + 1] in string.punctuation:
            index += 2
            continue
        if char == '[':
            stack.append(index)
        elif char == ']' and stack:
            start = stack.pop()
            if text[index + 1:index + 2] == '(' and (start == 0 or text[start - 1] != '!'):
                yield index + 2
                # A link cannot contain another link; keep the innermost one.
                stack.clear()
        index += 1


def exact_path_exists(path):
    """Check directory-entry spelling even on a case-insensitive filesystem."""
    current = ROOT
    for component in path.relative_to(ROOT).parts:
        if component == '..':
            current = current.parent
            continue
        try:
            if component not in {entry.name for entry in current.iterdir()}:
                return False
        except OSError:
            return False
        current /= component
    return current.exists()


def inline_link_targets(text):
    """Scan balanced destinations without ending at an inner parenthesis."""
    for start in inline_link_starts(text):
        while start < len(text) and text[start].isspace():
            start += 1
        index, depth = start, 0
        angle = index < len(text) and text[index] == '<'
        if angle:
            index += 1
        while index < len(text):
            char = text[index]
            if char == '\\' and index + 1 < len(text):
                index += 2
                continue
            if angle:
                if char == '>':
                    index += 1
                    break
                if char in '<\n':
                    break
            else:
                if char.isspace() or (char == ')' and depth == 0):
                    break
                if char == '(':
                    depth += 1
                elif char == ')':
                    depth -= 1
            index += 1
        if depth or (angle and (index == start or text[index - 1] != '>')):
            continue
        end = index
        while index < len(text) and text[index].isspace():
            index += 1
        if index > end and index < len(text) and text[index] in ('"', "'", '('):
            close = ')' if text[index] == '(' else text[index]
            index += 1
            while index < len(text) and text[index] != close:
                index += 2 if text[index] == '\\' else 1
            index += 1
            while index < len(text) and text[index].isspace():
                index += 1
        if index < len(text) and text[index] == ')':
            yield text[start:end]


def broken_links(path, text):
    """Each relative Markdown link whose file or heading does not exist."""
    relative = path.relative_to(ROOT).as_posix()
    problems = []
    # Blockquoted definitions apply to the whole document (CommonMark 218).
    # Strip each quote marker, but leave code indentation after it intact.
    text = re.sub(r'^(?: {0,3}>[ \t]?)+', '', text, flags=re.M)
    text = without_code_spans(without_indented_code(without_fenced_code(text)))
    # Check destinations at their definitions once, regardless of which
    # reference-link form uses them (or how many times the label is reused).
    links = list(inline_link_targets(text)) + [match['target'] for match in REFERENCE_LINK.finditer(text)]
    for target in links:
        link = re.sub(r'\\([' + re.escape(string.punctuation) + r'])', r'\1', target.strip('<>'))
        url = urlsplit(link)
        if url.scheme or url.netloc:
            continue  # absolute and protocol-relative external links
        target, anchor = unquote(url.path), unquote(url.fragment)
        resolved = (path.parent / target).resolve() if target else path
        if target.startswith('/'):
            problems.append(f'{relative}: link {link} is absolute; make it relative')
            continue
        if not resolved.is_relative_to(ROOT.resolve()):
            problems.append(f'{relative}: link {link} escapes the repository')
            continue
        if not exact_path_exists(path.parent / target if target else path):
            problems.append(f'{relative}: link {link} points to a missing file')
            continue
        if anchor and resolved.suffix == '.md':
            anchors = heading_anchors(resolved.read_text())
            if anchor not in anchors:
                problems.append(f'{relative}: link {link} names a heading that does not exist')
    return problems


def all_section_titles(files):
    titles = set()
    for path in files:
        if path.suffix == '.md':
            titles |= sections(path.read_text())
    return titles


LINE_BREAKS = '\n\r\x0b\x0c\x1c\x1d\x1e\x85\u2028\u2029'


def without_fences_or_comments(text):
    """Blank out fenced code and HTML comment blocks, in document order,
    keeping every line break so line numbers still match. As in
    CommonMark, a comment hides lines only when its `<!--` starts a line
    (after up to three spaces), and runs through the line that holds
    `-->`, or to the end if none does; a `<!--` in a code span or a
    paragraph hides nothing, and a fence inside a comment opens nothing."""
    output, fence, comment = [], None, False
    for line in text.splitlines(keepends=True):
        if comment:
            comment = '-->' not in line
        elif fence:
            if re.fullmatch(r' {0,3}' + re.escape(fence[0]) + '{' + str(len(fence)) + r',}[ \t]*[\r\n]*', line):
                fence = None
        elif re.match(r' {0,3}<!--', line):
            comment = '-->' not in line
        elif ((opening := re.match(r' {0,3}(`{3,}|~{3,})(.*)', line))
              and not (opening[1][0] == '`' and '`' in opening[2])):
            fence = opening[1]
        else:
            output.append(line)
            continue
        output.append(''.join(c if c in LINE_BREAKS else ' ' for c in line))
    return ''.join(output)


def codex_cut_problems(data, must_read=CODEX_MUST_READ, limit=CODEX_READ_LIMIT):
    """What is wrong with AGENTS.md, given as bytes, for an agent that reads
    only its first `limit` bytes: the `must_read` sections must open it, in
    order, after an introduction that names `project_doc_max_bytes`, and
    end within the limit. Only `#` and `##` lines outside fenced code and
    HTML comment blocks are seen as headings, and only they end a
    section: a `---` line can be a thematic break rather than a heading's
    underline. Missing a real heading only makes the end stricter, but
    the order and the introduction do not see a Setext, empty or quoted
    level-2 heading; and a `#` line that CommonMark does not read as a
    heading (inside a raw HTML block such as `<div>`, after a form feed or
    U+2028, or with a no-break space after its marks) still ends a
    section here. AGENTS.md uses none of these."""
    text = data.decode('utf-8')
    starts, offset = [], 0
    for line in text.splitlines(keepends=True):
        starts.append(offset)
        offset += len(line.encode('utf-8'))
    readable = without_fences_or_comments(text)
    lines = readable.splitlines()
    found = [(level, title, starts[number]) for level, title, number in headings(readable)
             if level <= 2 and HEADING.fullmatch(lines[number])]
    second = [(title, start) for level, title, start in found if level == 2]
    opening = [title for title, _ in second[:len(must_read)]]
    if opening != list(must_read):
        return [f'AGENTS.md must open with these sections, in this order: '
                f'{"; ".join(must_read)}. It opens with: {"; ".join(opening) or "none"}']
    problems = []
    if b'project_doc_max_bytes' not in data[:second[0][1]]:
        problems.append('AGENTS.md: its introduction, before the first section, must name '
                        'project_doc_max_bytes, the setting that makes Codex read only the '
                        'start of the file')
    last = second[len(must_read) - 1][1]
    end = next((start for _, _, start in found if start > last), len(data))
    if end > limit:
        problems.append(
            f'AGENTS.md: the sections Codex must read end at byte {end}, past the {limit} '
            f'it reads by default. Move how-it-works detail below "{must_read[-1]}", or '
            f'shorten without dropping or weakening a rule; if neither is possible, ask '
            f'the owner (docs/DECISIONS.md, "AGENTS.md puts first what Codex reads")')
    return problems


def whole_file_problems(data, limit=CODEX_READ_LIMIT):
    """AGENTS.md, given as bytes, must fit whole within what Codex reads by
    default, so no rule after the first sections is cut off. It is kept
    short on purpose (docs/DECISIONS.md, "AGENTS.md puts first what Codex
    reads")."""
    if len(data) > limit:
        return [f'AGENTS.md is {len(data)} bytes, past the {limit} Codex reads by default. '
                f'Keep it short: merge or shorten rules without weakening one, and put the '
                f'reasons in docs/DECISIONS.md (docs/DECISIONS.md, "AGENTS.md puts first what '
                f'Codex reads")']
    return []


# docs/DECISIONS-INDEX.md has one line per decision, and AGENTS.md sends
# every agent to it before deciding anything (docs/DECISIONS.md, "A one-line
# index of every decision").
DECISION_INDEX = 'docs/DECISIONS-INDEX.md'
DECISION_INDEX_LIMIT = 15 * 1024
# Antigravity reads only the first 24,000 bytes of AGENTS.md.
AGENTS_FIRST_READ = 24000
LIST_ITEM = re.compile(r'[ \t]*(?:[-*+]|\d+[.)])[ \t]')
INDEX_LINE = re.compile(r'- "(?P<title>[^"\n]+)": \S')
# A superseded decision's line says only where its rule went.
SUPERSEDED = re.compile(r'- "[^"\n]+": History; see ', re.IGNORECASE)
SEE = re.compile(r'\bsee "(?P<title>[^"\n]+)"', re.IGNORECASE)
INDEX_REASON = '(docs/DECISIONS.md, "A one-line index of every decision")'
# Lines past the limit move here, superseded lines first, then the oldest
# (docs/DECISIONS.md, "When the index reaches its limit").
DECISION_INDEX_ARCHIVE = 'docs/DECISIONS-INDEX-ARCHIVE.md'
ARCHIVE_REASON = '(docs/DECISIONS.md, "When the index reaches its limit")'


def decision_index_problems(decisions, index, limit=DECISION_INDEX_LIMIT, archive=''):
    """Every ## and ### decision in docs/DECISIONS.md has exactly one line,
    as - "Title": what it chose, in the index or in its archive; every line
    and every see "Title" in either names a decision that exists; the
    index's opening names its archive once the archive holds a line; the
    archive holds a live line only once no superseded line is left in the
    index; and the index alone stays short enough to read before every
    decision."""
    titles = {normalize(title): title
              for level, title, _ in headings(decisions) if level in (2, 3)}
    problems, lines, archived = [], {}, 0
    live_archived, superseded_left = [], []
    for path, text in ((DECISION_INDEX, index), (DECISION_INDEX_ARCHIVE, archive)):
        for line in text.splitlines():
            if not LIST_ITEM.match(line):
                continue
            match = INDEX_LINE.match(line)
            if not match:
                problems.append(f'{path}: "{line.strip()}" is not a decision line. Write it '
                                f'as - "Title": what was chosen, over what, and why '
                                f'{INDEX_REASON}')
                continue
            archived += path == DECISION_INDEX_ARCHIVE
            if path == DECISION_INDEX_ARCHIVE and not SUPERSEDED.match(line):
                live_archived.append(match['title'])
            if path == DECISION_INDEX and SUPERSEDED.match(line):
                superseded_left.append(match['title'])
            key = normalize(match['title'])
            if key not in titles:
                problems.append(f'{path}: "{match["title"]}" is not a decision in '
                                f'docs/DECISIONS.md. Use its heading as it is now, or remove '
                                f'the line if the decision went {INDEX_REASON}')
            elif key in lines:
                problems.append(f'{path}: "{match["title"]}" has two lines across the index '
                                f'and its archive; keep one {INDEX_REASON}')
            lines[key] = match['title']
        for see in SEE.finditer(text):
            if normalize(see['title']) not in titles:
                problems.append(f'{path}: see "{see["title"]}" names no decision in '
                                f'docs/DECISIONS.md; point to the one that replaced it '
                                f'{INDEX_REASON}')
    for key, title in titles.items():
        if key not in lines:
            problems.append(f'{DECISION_INDEX}: the decision "{title}" has no line. Add - '
                            f'"{title}": what it chose, over what, and why, in the change that '
                            f'adds the decision {INDEX_REASON}')
    if archived and DECISION_INDEX_ARCHIVE not in index.split('\n## ', 1)[0]:
        problems.append(f'{DECISION_INDEX} does not name {DECISION_INDEX_ARCHIVE}, which holds '
                        f'{archived} lines; say in its opening that older lines are there '
                        f'{ARCHIVE_REASON}')
    if live_archived and superseded_left:
        problems.append(f'{DECISION_INDEX_ARCHIVE} holds "{live_archived[0]}" while '
                        f'{DECISION_INDEX} still holds the superseded line '
                        f'"{superseded_left[0]}"; move superseded lines first {ARCHIVE_REASON}')
    size = len(index.encode())
    if size > limit:
        problems.append(f'{DECISION_INDEX} is {size} bytes, past its {limit}-byte limit; agents '
                        f'read it before deciding anything. Shorten lines, or move superseded '
                        f'lines, then the oldest, to {DECISION_INDEX_ARCHIVE}; never drop one '
                        f'or raise the limit {ARCHIVE_REASON}')
    return problems


START_OF_SESSION = re.compile(r'^- Start each session with.*?(?=^- |^#|\Z)', re.M | re.S)


def agents_md_index_problems(agents):
    """AGENTS.md's opening sends every agent to the index before it decides
    anything, and *Workflow rules* starts each session with the index
    groups the work touches, both within the first AGENTS_FIRST_READ bytes,
    which is all Antigravity reads. A bare mention of the path elsewhere
    does not count."""
    text = agents.encode()[:AGENTS_FIRST_READ].decode(errors='ignore')
    opening = ' '.join(text.split('\n## ', 1)[0].split())
    problems = []
    if not re.search(rf'Before deciding anything, read [^.]*`{re.escape(DECISION_INDEX)}`', opening):
        problems.append(f'AGENTS.md: its opening no longer says "Before deciding anything, read" '
                        f'the groups of `{DECISION_INDEX}` the work touches, within its first '
                        f'{AGENTS_FIRST_READ} bytes {INDEX_REASON}')
    start = START_OF_SESSION.search(text)
    if not start or 'the index groups your work touches' not in ' '.join(start[0].split()):
        problems.append(f'AGENTS.md: *Workflow rules* no longer starts each session with "the '
                        f'index groups your work touches", within its first {AGENTS_FIRST_READ} '
                        f'bytes {INDEX_REASON}')
    return problems

class CheckerTests(unittest.TestCase):
    """The checks themselves must catch what they claim to catch."""

    def setUp(self):
        self.fixture = ROOT / 'docs' / 'DECISIONS.md'

    def test_heading_fragments_are_case_sensitive(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Orientations')
            with patch.dict(globals(), ROOT=root):
                for fragment in ['ORIENTATIONS', '%4Frientations', 'Orientations']:
                    self.assertTrue(broken_links(page, f'[guide](guide.md#{fragment})'))
                for fragment in ['orientations', '%6Frientations']:
                    self.assertEqual(broken_links(page, f'[guide](guide.md#{fragment})'), [])

    def test_reference_titles_allow_escaped_delimiters(self):
        titles = [r'"a \" title"', r"'a \' title'", r'(a \) title)']
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Setup')
            with patch.dict(globals(), ROOT=root):
                for title in titles:
                    for target in ['missing.md', 'guide.md#missing']:
                        self.assertTrue(broken_links(page,
                            f'[guide][ref]\n\n[ref]: {target} {title}'))
                    self.assertEqual(broken_links(page,
                        f'[guide][ref]\n\n[ref]: guide.md#setup {title}'), [])

    def test_escaped_brackets_in_reference_definition_labels(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Setup')
            with patch.dict(globals(), ROOT=root):
                for label in [r'ref\]', r'ref\[', r'ref\\']:
                    for destination in ['missing.md', 'guide.md#missing']:
                        self.assertTrue(broken_links(page,
                            f'[guide][{label}]\n\n[{label}]: {destination}'))
                    self.assertEqual(broken_links(page,
                        f'[guide][{label}]\n\n[{label}]: guide.md#setup'), [])

    def test_balanced_and_escaped_brackets_in_link_text(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Setup')
            with patch.dict(globals(), ROOT=root):
                for label in ['see [guide]', r'see \] guide', r'see \[ guide', 'see [a [guide]]']:
                    self.assertTrue(broken_links(page, f'[{label}](missing.md)'))
                    self.assertTrue(broken_links(page, f'[{label}](guide.md#missing)'))
                    self.assertEqual(broken_links(page, f'[{label}](guide.md#setup)'), [])
                self.assertEqual(broken_links(page, r'\[guide](missing.md)'), [])

    def test_link_path_casing_is_exact_on_every_filesystem(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'Docs').mkdir()
            (root / 'Docs' / 'Guide.md').write_text('# Setup')
            with patch.dict(globals(), ROOT=root):
                for target in ['docs/Guide.md', 'Docs/guide.md', 'Docs/%67uide.md']:
                    self.assertTrue(broken_links(page, f'[guide]({target})'), target)
                for target in ['Docs/Guide.md', './Docs/Guide.md', 'Docs/../Docs/Guide.md']:
                    self.assertEqual(broken_links(page, f'[guide]({target}#setup)'), [])

    def test_balanced_parentheses_in_inline_destinations(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            with patch.dict(globals(), ROOT=root):
                for name in ['guide_(v2).md', 'guide_(v(2(x))).md']:
                    (root / name).write_text('# Setup')
                    for destination in [name, name.replace('(', r'\(').replace(')', r'\)')]:
                        self.assertEqual(broken_links(page, f'[guide]({destination}#setup)'), [])
                        self.assertEqual(broken_links(page, f'[guide]({destination}#setup "Guide title")'), [])
                        self.assertTrue(broken_links(page, f'[guide]({destination}#missing)'))
                self.assertTrue(broken_links(page, '[guide](missing_(v2).md#setup)'))

    def test_indented_atx_headings_are_real_sections(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            guide = root / 'guide.md'
            with patch.dict(globals(), ROOT=root):
                for spaces in range(4):
                    guide.write_text(' ' * spaces + '# Setup\n')
                    self.assertEqual(broken_citations(guide, 'guide.md, "Setup"', set()), [])
                    self.assertEqual(broken_links(guide, '[part](#setup)'), [])
                guide.write_text('    # Setup\n')
                self.assertTrue(broken_links(guide, '[part](#setup)'))

    def test_relative_link_queries_are_not_file_names(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            guide = root / 'guide.md'
            guide.write_text('# Setup')
            with patch.dict(globals(), ROOT=root):
                self.assertEqual(broken_links(guide, '[part](guide.md?plain=1#setup)'), [])
                self.assertTrue(broken_links(guide, '[part](guide.md?plain=1#missing)'))
                self.assertTrue(broken_links(guide, '[part](missing.md?plain=1#setup)'))

    def test_encoded_relative_links_are_resolved_inside_the_repository(self):
        with tempfile.TemporaryDirectory() as folder:
            parent = Path(folder).resolve()
            root = parent / 'repo'
            root.mkdir()
            guide = root / 'My Guide.md'
            guide.write_text('# Setup')
            (parent / 'outside.md').write_text('# Outside')
            with patch.dict(globals(), ROOT=root):
                readme = root / 'README.md'
                self.assertEqual(broken_links(readme, '[guide](My%20Guide.md#setup)'), [])
                self.assertTrue(broken_links(readme, '[guide](Missing%20Guide.md)'))
                self.assertEqual(broken_links(readme, '[outside](%2e%2e/outside.md)'),
                    ['README.md: link %2e%2e/outside.md escapes the repository'])

    def test_setext_headings_support_citations_and_anchors(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            guide = root / 'guide.md'
            guide.write_text('Setup\n=====\n\nDetails\n-------\n\n# Setup\n')
            with patch.dict(globals(), ROOT=root):
                self.assertEqual(broken_citations(guide, 'guide.md, "Setup"', set()), [])
                for anchor in ['setup', 'details', 'setup-1']:
                    self.assertEqual(broken_links(guide, f'[part](#{anchor})'), [], anchor)
                self.assertTrue(broken_links(guide, '[part](#missing)'))
                self.assertNotIn('fake', sections('```\nFake\n====\n```'))

    def test_code_examples_are_not_section_citations(self):
        missing = 'docs/NO-SUCH.md, "Example"'
        for code in [f'`{missing}`', f'``{missing}``',
                     f'> ```markdown\n> {missing}\n> ```',
                     f'    {missing}']:
            self.assertEqual(broken_citations(self.fixture, code, set()), [], code)
            self.assertTrue(broken_citations(self.fixture, missing + '\n\n' + code, set()))
        # Formatting only the file name as code is an ordinary real citation.
        self.assertTrue(broken_citations(self.fixture, '`docs/NO-SUCH.md`, "Example"', set()))
        self.assertTrue(broken_citations(self.fixture, '`docs/DECISIONS.md`, "Missing title"', set()))
        self.assertEqual(broken_citations(self.fixture, '`docs/DECISIONS.md`, "Orientations"', set()), [])

    def test_duplicate_heading_links_get_numbered_anchors(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            guide = root / 'guide.md'
            guide.write_text('# Repeat\n# Repeat\n# Repeat-1\n# Repeat\n')
            with patch.dict(globals(), ROOT=root):
                for anchor in ['repeat', 'repeat-1', 'repeat-1-1', 'repeat-2']:
                    self.assertEqual(broken_links(guide, f'[part](#{anchor})'), [], anchor)
                self.assertTrue(broken_links(guide, '[part](#repeat-3)'))

    def test_a_missing_section_is_reported(self):
        text = 'See docs/DECISIONS.md, "A section nobody wrote".'
        self.assertTrue(broken_citations(self.fixture, text, set()))

    def test_a_citation_wrapped_over_two_comment_lines_is_read(self):
        source = ROOT / 'Brickson' / 'Example.swift'
        text = '// See docs/DECISIONS.md,\n// "A section nobody wrote".'
        self.assertTrue(broken_citations(source, text, set()))

    def test_an_existing_section_is_accepted(self):
        text = 'See docs/DECISIONS.md, "Orientations", and AGENTS.md, *Gotchas*.'
        self.assertEqual(broken_citations(self.fixture, text, set()), [])

    def test_a_bold_lead_in_counts_as_a_section(self):
        self.assertIn('words never break', sections('- **Words never break.** Labels'))

    def test_a_numbered_heading_is_cited_without_its_number(self):
        self.assertIn('deploy', sections('## 5. Deploy'))

    def test_a_quoted_title_may_start_with_a_small_letter(self):
        # Skipping titles that start in lower case let every "iPhone Duo"
        # citation through unchecked.
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Decisions\n## iPhone Duo\n')
            with patch.dict(globals(), ROOT=root):
                self.assertEqual(broken_citations(page, 'guide.md, "iPhone Duo"', set()), [])
                for title in ['iPhone Dou', 'iPad Duo', 'the fold']:
                    self.assertEqual(broken_citations(page, f'guide.md, "{title}"', set()),
                                     [f'index.md: guide.md has no section "{title}"'])

    def test_quote_marks_around_a_file_name_are_not_a_title(self):
        source = ROOT / 'scripts' / 'example.py'
        for text in ['allowed("git stage docs/NO-SUCH.md")\nallowed("git status")',
                     'files = ("docs/NO-SUCH.md", "docs/OTHER.md")',
                     'See "docs/NO-SUCH.md" and "README.md".']:
            self.assertEqual(broken_citations(source, text, set()), [], text)

    def test_code_inside_a_quoted_title_is_read(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Decisions\n### `main` ruleset\n')
            with patch.dict(globals(), ROOT=root):
                self.assertEqual(broken_citations(page, 'guide.md,\n"`main` ruleset"', set()), [])
                self.assertEqual(broken_citations(page, 'guide.md, "`main` rules"', set()),
                                 ['index.md: guide.md has no section "`main` rules"'])
                # Code that could hold a citation is still not read as one.
                self.assertEqual(broken_citations(page, '`guide.md, "Missing"`', set()), [])

    def test_italic_code_in_an_instruction_file_is_not_a_title(self):
        agents = ROOT / 'AGENTS.md'
        self.assertEqual(broken_citations(agents, 'Press the *`Speak`* button.', set()), [])
        self.assertEqual(broken_citations(agents, 'Read *Use `x` here*.', {'use x here'}), [])
        self.assertTrue(broken_citations(agents, 'Read *Use `y` here*.', {'use x here'}))

    def test_a_string_after_a_file_name_in_code_is_not_a_title(self):
        # Joined comment lines run into the code after them; without a
        # comma, only a capital marks a title, as before.
        source = ROOT / 'Brickson' / 'Example.swift'
        for text in ['case .failed:\n    // The symbols are in docs/DESIGN.md\n    "bell.slash.fill"',
                     'cp README.md "build/README.md"',
                     'DOCS = [\n    # the briefing: AGENTS.md\n    "docs/HANDOFF.md",\n]']:
            self.assertEqual(broken_citations(source, text, set()), [], text)
        self.assertEqual(broken_citations(source, '// See docs/DECISIONS.md,\n// "iPhone Duet".', set()),
                         ['Brickson/Example.swift: docs/DECISIONS.md has no section "iPhone Duet"'])
        self.assertEqual(broken_citations(source, '// See docs/DECISIONS.md "No such title".', set()),
                         ['Brickson/Example.swift: docs/DECISIONS.md has no section "No such title"'])

    def test_a_lead_in_belongs_to_the_heading_above_it_whatever_the_line_breaks(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            for separator in ['\u2028', '\x0c', '\x85']:
                (root / 'guide.md').write_text(
                    f'# Doc\n## Alpha\nx{separator}y{separator}z\n## Beta\n- **Lead.** text\n')
                with patch.dict(globals(), ROOT=root):
                    self.assertEqual(broken_citations(page, 'guide.md, "Beta", *Lead*', set()), [])
                    self.assertTrue(broken_citations(page, 'guide.md, "Alpha", *Lead*', set()))

    def test_a_quotation_must_be_listed_and_appear_in_the_cited_file(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Rules\n\nLabels shrink, and never\nrender below '
                                           'their default size.\n')
            listed = {('index.md', 'guide.md', 'never render below their default size'),
                      ('index.md', 'guide.md', 'never render below their old size')}
            with patch.dict(globals(), ROOT=root, QUOTATIONS=listed):
                used = set()
                self.assertEqual(broken_citations(page,
                    'guide.md, "never render below their default size"', set(), used), [])
                self.assertEqual(used, {('index.md', 'guide.md',
                                         'never render below their default size')})
                self.assertEqual(broken_citations(page,
                    'guide.md, "never render below their old size"', set()),
                    ['index.md: guide.md does not contain the words '
                     '"never render below their old size"'])
                # Words the file contains are a title unless they are listed.
                self.assertEqual(broken_citations(page, 'guide.md, "Labels shrink"', set()),
                    ['index.md: guide.md has no section "Labels shrink"'])

    def test_a_title_after_a_cited_title_must_be_part_of_it(self):
        # Reading only the first title let a wrong *The fold* pass.
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text(
                '# Decisions\n\n## Orientations\n\n### The hinge\n\n'
                '- **Open: a thing nobody decided.** Text.\n'
                '- **Closed: a thing decided.** Text.\n\n'
                '## iPhone Duo\n\n### The fold\n\n'
                '- **Open: fewer than three categories.** Text.\n\n'
                '## Home\n\nText.\n')
            with patch.dict(globals(), ROOT=root):
                for text in ['guide.md, "iPhone Duo", *The fold*',
                             'guide.md, "iPhone Duo", "The fold"',
                             'guide.md, *iPhone Duo*, *The fold*',
                             'guide.md → "iPhone Duo" → *The fold*',
                             'guide.md, "iPhone Duo", *The fold*, *Open*',
                             'guide.md, "iPhone Duo", *Fewer than three categories*',
                             'guide.md, "iPhone Duo", "Orientations" and "Home"',
                             'guide.md, "iPhone Duo", "Orientations", and "Home"',
                             'guide.md, "Orientations", *The hinge*, "Home"',
                             'guide.md, *Home* and *The fold*',
                             'guide.md, "iPhone Duo", *The fold* and *Open*']:
                    self.assertEqual(broken_citations(page, text, set()), [], text)
                for text, title, beside in [
                        ('guide.md, "iPhone Duo", *The flod*', 'The flod', None),
                        ('guide.md, "iPhone Duo", "Orientations" and "Homes"', 'Homes', None),
                        ('guide.md, "iPhone Duo", *The hinge*', 'The hinge', 'iPhone Duo'),
                        ('guide.md, "Home", *Open*', 'Open', 'Home'),
                        ('guide.md, "iPhone Duo", *The fold*, *The hinge*',
                         'The hinge', 'The fold'),
                        ('guide.md, "iPhone Duo", *The fold* and *The hinge*',
                         'The hinge', 'iPhone Duo'),
                        ('guide.md, *Home* and *The flod*', 'The flod', None),
                        # A title found in many places counts only where it fits.
                        ('guide.md, "iPhone Duo", *Open*, *Closed*', 'Closed', 'Open')]:
                    problem = (f'index.md: guide.md has a section "{title}", but not in or '
                               f'beside "{beside}"' if beside else
                               f'index.md: guide.md has no section "{title}"')
                    self.assertEqual(broken_citations(page, text, set()), [problem], text)
                swift = root / 'Example.swift'
                self.assertEqual(broken_citations(swift,
                    '/// See guide.md, "iPhone Duo",\n/// *The flod*.', set()),
                    ['Example.swift: guide.md has no section "The flod"'])
                # Words after a title that are not one are left alone.
                (root / 'other.md').write_text('# Lessons\n## Rules\n')
                for text in ['guide.md, "iPhone Duo"; "The flod" is a typo',
                             'guide.md, "iPhone Duo", and the "flod"',
                             '(guide.md, "iPhone Duo"), *not* the hinge',
                             'guide.md, "iPhone Duo", "(see below)"',
                             'guide.md, "iPhone Duo", *(R0, a new thread)*',
                             'guide.md, "iPhone Duo", and *Rules* (other.md)',
                             'guide.md, *Home*, and "other.md", "Rules"']:
                    self.assertEqual(broken_citations(page, text, set()), [], text)

    def test_a_wrong_title_after_a_cited_title_is_reported_once(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            agents = root / 'AGENTS.md'
            (root / 'guide.md').write_text('# Decisions\n## iPhone Duo\n### The fold\n')
            with patch.dict(globals(), ROOT=root):
                self.assertEqual(broken_citations(agents,
                    'See guide.md, "iPhone Duo", *The flod*.', set()),
                    ['AGENTS.md: guide.md has no section "The flod"'])

    def test_external_titles_after_a_cited_title_are_skipped(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            page = root / 'index.md'
            (root / 'guide.md').write_text('# Handoff\n')
            text = '`guide.md` → *Decided but NOT built* and *Known limits and issues*'
            first = ('index.md', 'guide.md', 'Decided but NOT built')
            second = ('index.md', 'guide.md', 'Known limits and issues')
            with patch.dict(globals(), ROOT=root, EXTERNAL={first, second}):
                used = set()
                self.assertEqual(broken_citations(page, text, set(), used), [])
                self.assertEqual(used, {first, second})
            with patch.dict(globals(), ROOT=root, EXTERNAL={first}):
                self.assertEqual(broken_citations(page, text, set()),
                    ['index.md: guide.md has no section "Known limits and issues"'])

    def test_a_lead_in_is_cited_by_its_label_or_its_words(self):
        titles = sections('- **Open: fewer than three everyday categories.** A cell')
        self.assertLessEqual({'open: fewer than three everyday categories', 'open',
                              'fewer than three everyday categories'}, titles)
        self.assertEqual(sections('## Phase 1: Build'), {'phase 1: build'})

    def test_a_bare_title_in_an_instruction_file_must_exist(self):
        skill = ROOT / '.github' / 'skills' / 'code-review' / 'SKILL.md'
        self.assertTrue(broken_citations(skill, 'Read *No such section*.', set()))
        self.assertEqual(broken_citations(skill, 'Read *Gotchas*.', {'gotchas'}), [])

    def test_a_missing_file_or_heading_is_reported(self):
        readme = ROOT / 'README.md'
        self.assertTrue(broken_links(readme, '[x](docs/NO-SUCH-FILE.md)'))
        self.assertTrue(broken_links(readme, '[x](docs/NO-SUCH-FILE.md "a title")'))
        self.assertTrue(broken_links(readme, '[x](docs/DECISIONS.md#no-such-heading)'))
        self.assertEqual(broken_links(readme, '[x](docs/DECISIONS.md#orientations)'), [])
        self.assertEqual(broken_links(readme, '[x](https://example.com/a.md)'), [])

    def test_markdown_code_does_not_create_links(self):
        readme = ROOT / 'README.md'
        missing = '[sample](docs/NO-SUCH.md)'
        for code in [f'`{missing}`', f'``a ` {missing}``',
                     f'~~~markdown\n{missing}\n~~~',
                     f'````markdown\n```\n{missing}\n````',
                     f'~~~markdown\n{missing}']:
            self.assertEqual(broken_links(readme, code), [], code)
            self.assertTrue(broken_links(readme, missing + '\n\n' + code))
        self.assertTrue(broken_links(readme, '`unclosed ' + missing))
        self.assertTrue(broken_links(readme, '```code``` ' + missing))

    def test_relative_links_cannot_escape_the_checkout(self):
        with tempfile.TemporaryDirectory() as folder:
            parent = Path(folder).resolve()
            root = parent / 'repo'
            root.mkdir()
            (parent / 'outside.md').write_text('# Outside')
            (root / 'inside.md').write_text('# Inside')
            (root / 'shortcut.md').symlink_to(parent / 'outside.md')
            with patch.dict(globals(), ROOT=root):
                readme = root / 'README.md'
                for target in ['../outside.md', 'shortcut.md', '../missing.md']:
                    self.assertEqual(broken_links(readme, f'[link]({target})'),
                        [f'README.md: link {target} escapes the repository'])
                self.assertEqual(broken_links(readme, '[link](inside.md#inside)'), [])

    def test_indented_code_examples_are_not_links(self):
        readme = ROOT / 'README.md'
        for text in ['    [sample](docs/NO-SUCH.md)', '\t[sample](docs/NO-SUCH.md)',
                     'Example:\n\n    [sample](docs/NO-SUCH.md)\n',
                     '>     [sample](docs/NO-SUCH.md)']:
            self.assertEqual(broken_links(readme, text), [], text)
        # Indentation cannot interrupt an existing paragraph.
        self.assertTrue(broken_links(readme, 'Paragraph\n    [sample](docs/NO-SUCH.md)'))
        self.assertTrue(broken_links(readme, '    example\n\n[sample](docs/NO-SUCH.md)'))
        self.assertTrue(broken_links(readme, '- Item\n\n    [sample](docs/NO-SUCH.md)'))

    def test_angle_bracketed_inline_destinations_keep_spaces(self):
        # Capturing only non-whitespace targets loses this valid link form.
        readme = ROOT / 'README.md'
        for title in ['', ' "a title"']:
            self.assertEqual(broken_links(readme,
                f'[guide](<docs/NO SUCH FILE.md>{title})'),
                ['README.md: link docs/NO SUCH FILE.md points to a missing file'])
        self.assertEqual(broken_links(readme,
            '[guide](<docs/DECISIONS.md#orientations>)'), [])
        self.assertEqual(broken_links(readme,
            '[guide](<https://example.com/a%20b>)'), [])

    def test_a_github_anchor_drops_punctuation(self):
        self.assertEqual(slug('Reviews, updates and GitHub settings'),
                         'reviews-updates-and-github-settings')

    def test_reference_links_report_missing_files_and_headings(self):
        # Removing definition scanning must break every reference-link form.
        readme = ROOT / 'README.md'
        for usage in ['[guide][ref]', '[ref][]', '[ref]']:
            for target, problem in [
                    ('docs/NO-SUCH-FILE.md', 'points to a missing file'),
                    ('docs/DECISIONS.md#no-such-heading',
                     'names a heading that does not exist')]:
                with self.subTest(usage=usage, target=target):
                    text = f'{usage}\n\n[ref]: {target} "Guide"\n'
                    self.assertEqual(broken_links(readme, text),
                                     [f'README.md: link {target} {problem}'])

    def test_reference_links_accept_existing_files_anchors_and_external_links(self):
        readme = ROOT / 'README.md'
        for usage in ['[guide][ref]', '[ref][]', '[ref]']:
            for target in ['docs/DECISIONS.md#orientations',
                           '<docs/DECISIONS.md#orientations>',
                           'https://example.com/a.md', 'mailto:test@example.com']:
                with self.subTest(usage=usage, target=target):
                    text = f'{usage}\n\n[ref]: {target} "Guide"\n'
                    self.assertEqual(broken_links(readme, text), [])
        self.assertEqual(broken_links(self.fixture,
                                      '[here][]\n\n[here]: #orientations'), [])

    def test_fenced_reference_definitions_are_ignored(self):
        readme = ROOT / 'README.md'
        text = '```markdown\n[ref][]\n\n[ref]: docs/NO-SUCH-FILE.md\n```'
        self.assertEqual(broken_links(readme, text), [])

    def test_blockquoted_reference_definitions_are_checked(self):
        # Removing quote-prefix normalization loses these missing destinations.
        readme = ROOT / 'README.md'
        for prefix in ['> ', '>', '   > ', '> > ']:
            for target, problem in [
                    ('docs/NO-SUCH-FILE.md', 'points to a missing file'),
                    ('docs/DECISIONS.md#no-such-heading',
                     'names a heading that does not exist')]:
                with self.subTest(prefix=prefix, target=target):
                    text = f'[guide]\n\n{prefix}[guide]: {target}\n'
                    self.assertEqual(broken_links(readme, text),
                                     [f'README.md: link {target} {problem}'])
        self.assertEqual(broken_links(readme,
            '[guide]\n\n> [guide]:\n> docs/NO-SUCH-FILE.md\n'),
            ['README.md: link docs/NO-SUCH-FILE.md points to a missing file'])
        self.assertEqual(broken_links(readme,
            '[guide]\n\n> [guide]: docs/DECISIONS.md#orientations\n'), [])

    def test_blockquoted_code_is_not_a_reference_definition(self):
        # Quote removal must retain four-space indentation and fenced code.
        readme = ROOT / 'README.md'
        for text in [
                '>     [guide]: docs/NO-SUCH-FILE.md',
                '    > [guide]: docs/NO-SUCH-FILE.md',
                '> ```markdown\n> [guide]: docs/NO-SUCH-FILE.md\n> ```']:
            with self.subTest(text=text):
                self.assertEqual(broken_links(readme, text), [])

    def test_reference_destinations_can_follow_on_the_next_line(self):
        readme = ROOT / 'README.md'
        text = '[ref][]\n\n   [ref]:\n  <docs/NO-SUCH-FILE.md>\n'
        self.assertEqual(broken_links(readme, text),
                         ['README.md: link docs/NO-SUCH-FILE.md points to a missing file'])

    def test_non_link_bracketed_text_is_not_a_reference_definition(self):
        readme = ROOT / 'README.md'
        for text in ['[example]: ordinary prose, not a link definition',
                     '[ref]: docs/NO-SUCH-FILE.md "title" trailing text',
                     '    [ref]: docs/NO-SUCH-FILE.md', '[^note]: explanation']:
            with self.subTest(text=text):
                self.assertEqual(broken_links(readme, text), [])


class CodexCutTests(unittest.TestCase):
    """A rule moved past what Codex reads of AGENTS.md by default must fail."""

    MUST_READ = ('First', 'Second')

    def problems(self, text, limit=64):
        return codex_cut_problems(text.encode('utf-8'), self.MUST_READ, limit)

    def test_sections_that_end_within_the_limit_pass(self):
        text = 'Intro project_doc_max_bytes.\n\n## First\n\nA.\n\n## Second\n\nB.\n\n## Later\n' + 'x' * 200
        self.assertEqual(self.problems(text), [])

    def test_a_must_read_section_that_ends_past_the_limit_fails(self):
        text = 'Intro project_doc_max_bytes.\n\n## First\n\nA.\n\n## Second\n\n' + 'B' * 60 + '\n\n## Later\n'
        self.assertTrue(self.problems(text))

    def test_the_limit_is_counted_in_bytes_not_characters(self):
        # Twenty two-byte letters put Later 20 bytes further on than 20 characters.
        text = 'project_doc_max_bytes\n## First\n## Second\n' + 'é' * 20 + '\n## Later\n'
        characters = text.index('## Later')
        byte_offset = len(text[:characters].encode('utf-8'))
        self.assertEqual(byte_offset, characters + 20)
        self.assertTrue(self.problems(text, limit=characters))
        self.assertEqual(self.problems(text, limit=byte_offset), [])

    def test_the_must_read_sections_come_first_and_in_order(self):
        for headings_in_order in (['Second', 'First'], ['Other', 'First', 'Second'], ['First']):
            text = 'project_doc_max_bytes\n' + ''.join(f'## {title}\n' for title in headings_in_order)
            self.assertTrue(self.problems(text, limit=10_000), headings_in_order)

    def test_a_heading_inside_fenced_code_is_not_a_section(self):
        text = 'project_doc_max_bytes\n## First\n```\n## Later\n```\n## Second\nB.\n## Later\n' + 'x' * 100
        self.assertEqual(self.problems(text), [])

    def test_a_comment_marker_that_does_not_start_a_line_hides_nothing(self):
        for text in ('project_doc_max_bytes\n## First\nAn unclosed `<!--`.\n## Second\nB.\n## Later\n',
                     'project_doc_max_bytes\n## First\n<!--\n```\n-->\n## Second\nB.\n## Later\n'):
            with self.subTest(text=text):
                self.assertEqual(self.problems(text, limit=10_000), [])
        text = 'project_doc_max_bytes\n## First\nSee <!--\n## Other\n-->\n## Second\n## Later\n'
        self.assertTrue(self.problems(text, limit=10_000))

    def test_a_comment_opened_inside_fenced_code_hides_nothing(self):
        text = 'project_doc_max_bytes\n## First\n```html\n<!--\n```\n## Second\nB.\n## Later\n' + 'x' * 100
        self.assertEqual(self.problems(text), [])

    def test_the_introduction_must_name_project_doc_max_bytes(self):
        for text in ('Intro.\n## First\n## Second\n## Later\n',
                     'Intro.\n## First\nproject_doc_max_bytes\n## Second\n## Later\n',
                     'Intro.\n## First\n## Second\n## Later\nproject_doc_max_bytes\n'):
            with self.subTest(text=text):
                self.assertTrue(self.problems(text, limit=10_000))

    def test_a_subsection_of_the_last_must_read_section_counts_as_part_of_it(self):
        text = 'project_doc_max_bytes\n## First\n## Second\n### Part\n' + 'B' * 60 + '\n## Later\n'
        self.assertTrue(self.problems(text))

    def test_a_heading_inside_an_html_comment_does_not_end_a_section(self):
        for comment in ('<!--\n## Draft\n-->\n', '<!--\n## Draft\n'):
            with self.subTest(comment=comment):
                text = 'project_doc_max_bytes\n## First\n## Second\n' + comment + 'B' * 60 + '\n## Later\n'
                self.assertTrue(self.problems(text))
        # A comment never closed runs to the end, hiding a heading well past its first line.
        text = 'project_doc_max_bytes\n## First\n## Second\n<!--\n\n\n## Later\n' + 'x' * 100
        self.assertTrue(self.problems(text))

    def test_only_a_hash_heading_ends_a_section(self):
        # A thematic break after a list item, then two Setext headings,
        # which the check does not count: it stops only stricter.
        for lines in ('- Item\n  continued.\n---\n', 'Words\n---\n', 'Words\n===\n'):
            with self.subTest(lines=lines):
                text = 'project_doc_max_bytes\n## First\n## Second\n' + lines + 'B' * 60 + '\n## Later\n'
                self.assertTrue(self.problems(text))

    def test_agents_md_puts_what_codex_must_read_within_its_default_limit(self):
        self.assertEqual(codex_cut_problems((ROOT / 'AGENTS.md').read_bytes()), [])

    def test_a_whole_file_past_the_limit_fails(self):
        text = 'Intro project_doc_max_bytes.\n\n## First\n\nA.\n\n## Second\n\nB.\n\n## Later\n' + 'x' * 200
        self.assertTrue(whole_file_problems(text.encode('utf-8'), limit=64))
        self.assertEqual(whole_file_problems(text.encode('utf-8'), limit=len(text)), [])

    def test_agents_md_fits_whole_within_codexs_default_limit(self):
        self.assertEqual(whole_file_problems((ROOT / 'AGENTS.md').read_bytes()), [])


class DocumentTests(unittest.TestCase):
    """Renaming a cited section, or moving a linked file, must fail."""

    def test_integration_stop_recovery(self):
        decisions = (ROOT / 'docs/DECISIONS.md').read_text()
        rule = decisions.split('**Agent commits are reviewed', 1)[1].split('\n- **', 1)[0]
        self.assertIn('Save progress before honoring a stop so the owner can continue or abort.',
                      ' '.join(rule.split()))

    def test_agent_work_is_reviewed_before_integration_with_hooks_off(self):
        guide = (ROOT / 'docs/AGENT-BRIDGE.md').read_text()
        getting_started = (ROOT / 'docs/GETTING_STARTED.md').read_text()
        review = guide.index('python3 -I scripts/agent-bridge.py review JOB')
        pinned = guide.index('uses that ID for every review and integration step', review)
        trusted = guide.index('including a merge or a change later reverted', pinned)
        modes = guide.index('executable modes and symlinks', trusted)
        merge = guide.index(
            'python3 -I scripts/agent-bridge.py integrate REVIEW --merge', modes)
        cherry_pick = guide.index(
            'python3 -I scripts/agent-bridge.py integrate REVIEW --cherry-pick '
            'FULL_COMMIT1 FULL_COMMIT2', merge)
        continuation = guide.index(
            'python3 -I scripts/agent-bridge.py integrate REVIEW --continue', cherry_pick)
        conflict_boundary = guide.index(
            'requires every trusted hook,\nthe privacy check and the bridge in both the index',
            continuation)
        self.assertLess(review, pinned)
        self.assertLess(pinned, trusted)
        self.assertLess(trusted, modes)
        self.assertLess(modes, merge)
        self.assertLess(merge, cherry_pick)
        self.assertLess(cherry_pick, continuation)
        self.assertLess(continuation, conflict_boundary)
        self.assertIn('collide with incoming paths, including ignored files',
                      ' '.join(guide[cherry_pick:continuation].split()))
        self.assertIn('refuses staged, unstaged and untracked replacements',
                      ' '.join(guide[conflict_boundary:].split()))
        self.assertIn("Python's `-I` starts the bridge without repository-local startup\nmodules",
                      guide[continuation:])
        self.assertIn('never changes `core.hooksPath`', guide[continuation:])
        self.assertIn('[After a write job](AGENT-BRIDGE.md#after-a-write-job)', getting_started)
        self.assertIn('For an agy write job, use the bridge to fetch, review and integrate',
                      ' '.join(getting_started.split()))

    def test_review_guide_covers_omitted_file_contents_and_uses_bridge_recovery(self):
        guide = (ROOT / 'docs/AGENT-BRIDGE.md').read_text()
        section = guide.split('### After a write job', 1)[1].split('\n## ', 1)[0]
        before_merge = section.split('integrate REVIEW --merge', 1)[0]
        self.assertIn('Binary files', before_merge)
        self.assertIn('inspect the files at the recorded commits', ' '.join(before_merge.split()))
        self.assertIn('integrate REVIEW --abort', section)
        self.assertNotRegex(section, r'\b(?:merge|cherry-pick)\s+--abort\b')

    def test_only_the_repositorys_own_files_are_read(self):
        # Files git ignores are not the repository's: a bridge job's brief
        # under build/ may cite a section that does not exist yet, and
        # Apple's exported skills sit in an ignored folder. New files not
        # yet added are the repository's, and are read.
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            env = {**os.environ, 'GIT_CONFIG_GLOBAL': os.devnull, 'GIT_CONFIG_NOSYSTEM': '1'}

            def git(*args):
                subprocess.run(['git', '-C', str(root), '-c', 'user.name=t',
                                '-c', 'user.email=t@example.com', *args],
                               check=True, capture_output=True, env=env)

            git('init', '-q')
            files = {'.gitignore': 'build/\nxcode-skills/\n', 'kept.md': '# Kept\n',
                     'gone.md': '# Gone\n', 'docs/new name.md': '# New\n',
                     'build/agent-bridge/job/brief.md': 'See docs/DECISIONS.md, "Not yet".\n',
                     'xcode-skills/skill/SKILL.md': '# Apple\n'}
            for name, text in files.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(text)
            git('add', '.gitignore', 'kept.md', 'gone.md')
            git('commit', '-q', '-m', 'start')
            (root / 'gone.md').unlink()
            read = [path.relative_to(root).as_posix() for path in tracked_files(root)]
        self.assertEqual(read, ['docs/new name.md', 'kept.md'])

    def test_every_cited_section_and_relative_link_resolves(self):
        files = tracked_files()
        titles = all_section_titles(files)
        problems, used = [], set()
        for path in files:
            text = path.read_text()
            problems += broken_citations(path, text, titles, used)
            if path.suffix == '.md':
                problems += broken_links(path, text)
        self.assertEqual(problems, [], '\n' + '\n'.join(problems))
        # An exception for a citation that is gone must go too.
        unused = sorted((EXTERNAL | QUOTATIONS) - used)
        self.assertEqual(unused, [], 'nothing cites these EXTERNAL or QUOTATIONS entries')


class DecisionIndexTests(unittest.TestCase):
    """A decision with no index line, or a line for a decision that is gone,
    must fail (docs/DECISIONS.md, "A one-line index of every decision")."""

    DECISIONS = ('# Decisions\n\nIntro.\n\n## Orientations\n\nText.\n\n'
                 '### The fold\n\nText.\n\n## Old layout\n\n*History.*\n')
    INDEX = ('# Decision index\n\nIntro.\n\n## Devices\n'
             '- "Orientations": Chose portrait over all four, because of X.\n'
             '- "The fold": Owner\'s call. A wider gap at the fold.\n'
             '- "Old layout": History; see "Orientations".\n')

    def assertProblem(self, problems, words, note=None):
        """Exactly one problem, and it is the expected one, so a test cannot
        pass on some other problem its edit happens to cause."""
        self.assertEqual(len(problems), 1, note or problems)
        self.assertIn(words, problems[0], note)

    def test_a_complete_index_passes(self):
        self.assertEqual(decision_index_problems(self.DECISIONS, self.INDEX), [])

    def test_a_decision_with_no_line_fails(self):
        for title in ['Orientations', 'The fold']:
            index = re.sub(rf'^- "{title}":.*\n', '', self.INDEX, flags=re.M)
            index = index.replace(f'see "{title}"', 'see "The fold"')
            self.assertProblem(decision_index_problems(self.DECISIONS, index),
                               f'the decision "{title}" has no line', title)

    def test_a_line_for_a_decision_that_is_gone_fails(self):
        index = self.INDEX + '- "Renamed away": Chose A over B, because C.\n'
        self.assertProblem(decision_index_problems(self.DECISIONS, index),
                           '"Renamed away" is not a decision in docs/DECISIONS.md')

    def test_a_decision_with_two_lines_fails(self):
        index = self.INDEX + '- "orientations.": Chose A over B, because C.\n'
        self.assertProblem(decision_index_problems(self.DECISIONS, index),
                           '"orientations." has two lines')

    def test_a_list_item_not_in_the_line_form_fails(self):
        for line in ['- Orientations: no quote marks.\n', '* "Orientations": wrong bullet.\n',
                     '- "Orientations" with no colon.\n']:
            index = self.INDEX + line
            self.assertProblem(decision_index_problems(self.DECISIONS, index),
                               f'"{line.strip()}" is not a decision line', line)

    def test_a_pointer_to_a_decision_that_is_gone_fails(self):
        for pointer in ['see', 'See', 'SEE']:
            index = self.INDEX.replace('see "Orientations"', f'{pointer} "Home version 0"')
            self.assertProblem(decision_index_problems(self.DECISIONS, index),
                               'see "Home version 0" names no decision', pointer)

    def test_an_index_past_its_limit_fails(self):
        size = len(self.INDEX.encode())
        self.assertEqual(decision_index_problems(self.DECISIONS, self.INDEX, limit=size), [])
        self.assertProblem(decision_index_problems(self.DECISIONS, self.INDEX, limit=size - 1),
                           f'is {size} bytes, past its {size - 1}-byte limit')

    def test_titles_in_code_are_not_decisions(self):
        decisions = self.DECISIONS + '\n```\n## Not a decision\n```\n'
        self.assertEqual(decision_index_problems(decisions, self.INDEX), [])

    # Lines past the limit move to the archive, never the limit rising
    # (docs/DECISIONS.md, "When the index reaches its limit").
    MOVED = '- "Old layout": History; see "Orientations".\n'
    LIVE = '- "Orientations": Chose portrait over all four, because of X.\n'

    def moved(self, line=MOVED):
        """The index with one line moved to the archive, naming the archive."""
        index = self.INDEX.replace(line, '').replace(
            'Intro.', f'Intro. Older lines are in `{DECISION_INDEX_ARCHIVE}`.')
        archive = '# Older decision lines\n\nIntro.\n\n## Devices\n' + line
        return index, archive

    def test_a_line_moved_to_the_archive_counts(self):
        for line in [self.MOVED, self.LIVE]:
            index, archive = self.moved(line)
            if line == self.LIVE:
                index, archive = index.replace(self.MOVED, ''), archive + self.MOVED
            self.assertEqual(
                decision_index_problems(self.DECISIONS, index, archive=archive), [], line)

    def test_a_decision_with_a_line_in_both_files_fails(self):
        _, archive = self.moved()
        index = self.INDEX.replace('Intro.', f'Intro. See also `{DECISION_INDEX_ARCHIVE}`.')
        self.assertProblem(decision_index_problems(self.DECISIONS, index, archive=archive),
                           '"Old layout" has two lines')

    def test_a_live_line_moved_before_a_superseded_one_fails(self):
        index, archive = self.moved(self.LIVE)
        self.assertProblem(decision_index_problems(self.DECISIONS, index, archive=archive),
                           f'{DECISION_INDEX_ARCHIVE} holds "Orientations" while '
                           f'{DECISION_INDEX} still holds the superseded line "Old layout"')

    def test_a_superseded_line_counts_in_any_letter_case(self):
        for words in ['History; See', 'HISTORY; SEE', 'history; see']:
            index, archive = self.moved(self.LIVE)
            index = index.replace('History; see', words)
            self.assertProblem(decision_index_problems(self.DECISIONS, index, archive=archive),
                               'still holds the superseded line "Old layout"', words)

    def test_only_the_indexs_opening_names_the_archive(self):
        index, archive = self.moved()
        index = index.replace(f' Older lines are in `{DECISION_INDEX_ARCHIVE}`.', '')
        index = index.replace('fold.\n', f'fold. See `{DECISION_INDEX_ARCHIVE}`.\n')
        self.assertProblem(decision_index_problems(self.DECISIONS, index, archive=archive),
                           f'{DECISION_INDEX} does not name {DECISION_INDEX_ARCHIVE}')

    def test_the_archive_is_not_counted_against_the_limit(self):
        index, archive = self.moved()
        archive += '- "The fold": ' + 'Long. ' * 5000 + '\n'
        index = index.replace('- "The fold": Owner\'s call. A wider gap at the fold.\n', '')
        size = len(index.encode())
        self.assertEqual(
            decision_index_problems(self.DECISIONS, index, limit=size, archive=archive), [])

    def test_an_archive_the_index_does_not_name_fails(self):
        index, archive = self.moved()
        index = index.replace(f' Older lines are in `{DECISION_INDEX_ARCHIVE}`.', '')
        self.assertProblem(decision_index_problems(self.DECISIONS, index, archive=archive),
                           f'{DECISION_INDEX} does not name {DECISION_INDEX_ARCHIVE}')

    def test_the_archives_lines_and_pointers_are_checked(self):
        index, archive = self.moved()
        fold = '- "The fold": Owner\'s call. A wider gap at the fold.\n'
        for line, words in [('- Orientations: no quote marks.\n',
                             '"- Orientations: no quote marks." is not a decision line'),
                            ('- "Gone": Chose A over B, because C.\n',
                             '"Gone" is not a decision'),
                            ('- "The fold": History; see "Home version 0".\n',
                             'see "Home version 0" names no decision')]:
            # A moved line leaves the index, so only the archive's problem shows.
            moved_index = index.replace(fold, '') if '"The fold"' in line else index
            self.assertProblem(
                decision_index_problems(self.DECISIONS, moved_index, archive=archive + line),
                f'{DECISION_INDEX_ARCHIVE}: {words}', line)

    def test_the_limit_names_the_archive(self):
        size = len(self.INDEX.encode())
        self.assertProblem(decision_index_problems(self.DECISIONS, self.INDEX, limit=size - 1),
                           f'move superseded lines, then the oldest, to '
                           f'{DECISION_INDEX_ARCHIVE}')

    def test_the_repositorys_index_matches_its_decisions(self):
        archive = ROOT / DECISION_INDEX_ARCHIVE
        problems = decision_index_problems(
            (ROOT / 'docs/DECISIONS.md').read_text(), (ROOT / DECISION_INDEX).read_text(),
            archive=archive.read_text() if archive.exists() else '')
        self.assertEqual(problems, [], '\n' + '\n'.join(problems))

    AGENTS = ('# Briefing\n\nIntro. Before deciding anything, read the groups of\n'
              '`docs/DECISIONS-INDEX.md` (one line per decision) your work touches.\n\n'
              '## Workflow rules\n\n- Record decisions, each with its line in\n'
              '  `docs/DECISIONS-INDEX.md`.\n- Start each session with `git status`, then read\n'
              '  the index groups your work touches with their entries.\n- Next.\n')

    def test_agents_md_sends_every_agent_to_the_index(self):
        self.assertEqual(agents_md_index_problems(self.AGENTS), [])
        # Claude Code reads AGENTS.md through CLAUDE.md, Codex reads it
        # directly, and Antigravity reads only its first AGENTS_FIRST_READ bytes.
        problems = agents_md_index_problems((ROOT / 'AGENTS.md').read_text())
        self.assertEqual(problems, [], '\n' + '\n'.join(problems))

    def test_agents_md_without_the_opening_directive_fails(self):
        # The later "each with its line" mention must not keep this passing.
        agents = self.AGENTS.replace('Before deciding anything, read', 'Agents may read')
        self.assertProblem(agents_md_index_problems(agents), 'its opening no longer says')

    def test_agents_md_without_the_start_of_session_step_fails(self):
        for agents in [self.AGENTS.replace('the index groups your work touches', 'the decisions'),
                       self.AGENTS.replace('## Workflow rules\n', '## Workflow rules\n\n'
                                           + 'x' * AGENTS_FIRST_READ + '\n')]:
            self.assertProblem(agents_md_index_problems(agents),
                               'no longer starts each session')

class IssueFormTests(unittest.TestCase):
    """Dropping the privacy warning, or allowing blank issues, must fail."""

    def test_the_bug_form_warns_that_issues_are_public(self):
        form = (ROOT / '.github/ISSUE_TEMPLATE/something-went-wrong.yml').read_text()
        self.assertIn('**This page is public.**', form)
        self.assertIn("don't include the words of your own phrases", form)
        for method in ['Touch', 'Voice Control', 'Switch Control', 'Full Keyboard Access',
                       'AssistiveTouch with Dwell', 'Head tracking', 'Eye Tracking']:
            self.assertIn(f'- {method}', form)

    def test_every_issue_starts_from_a_form(self):
        config = (ROOT / '.github/ISSUE_TEMPLATE/config.yml').read_text()
        self.assertRegex(config, r'(?m)^blank_issues_enabled: false$')
        self.assertIn('/security/policy', config)


if __name__ == '__main__':
    unittest.main()
