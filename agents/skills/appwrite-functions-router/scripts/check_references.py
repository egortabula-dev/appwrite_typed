#!/usr/bin/env python3
"""Lists the names in the skill that the code of appwrite_typed lacks.

Copied from the appwrite-typed skill and adapted for appwrite-functions-router:
text inside string literals of a Dart snippet ('Purged $count orders') is
not API and is skipped, and every reference file must keep the shape the
skill promises (a Contents list when it is long, and the closing sections
"Not supported / limits" and "See also").

Every identifier written in backticks or in a Dart snippet of SKILL.md and
references/*.md that looks like API (a type in UpperCamelCase, or a call
`name(`) must occur somewhere in the packages or the generated examples of
the checkout. A name that occurs nowhere was invented or has been renamed.

Usage, from anywhere:
    python3 <AWT>/agents/skills/appwrite-functions-router/scripts/check_references.py

Exits 1 and prints file:line name for every unknown name; 0 when all are
known. Names of the application in a snippet (its repository, its failure
type) are declared in the file that uses them, in a comment anywhere in it:
`<!-- app-names: PostFailure fromDocument -->`. Names of Dart, Flutter,
fpdart and the Appwrite SDKs are in ALLOWED below.
"""

from __future__ import annotations

import pathlib
import re
import sys

SKILL = pathlib.Path(__file__).resolve().parent.parent
AWT = SKILL.parent.parent.parent

# Names that belong to the application in the snippets, to Dart, Flutter,
# fpdart or test libraries, not to appwrite_typed.
ALLOWED = {
    # Dart and Flutter
    'String', 'int', 'double', 'num', 'bool', 'List', 'Map', 'Set', 'Future',
    'FutureOr', 'Stream', 'Duration', 'DateTime', 'Uri', 'Object', 'Iterable',
    'Uint8List', 'Exception', 'Error', 'StackTrace', 'Function', 'Null',
    'StreamSubscription', 'StreamController', 'Completer', 'Timer', 'File',
    'Platform', 'JsonEncoder', 'Widget', 'BuildContext', 'State',
    'StatelessWidget', 'StatefulWidget', 'Text', 'MaterialApp', 'Cubit',
    'Bloc', 'Emitter', 'Equatable', 'Zone', 'Process', 'Directory',
    # fpdart
    'TaskEither', 'Either', 'Option', 'Some', 'None', 'Left', 'Right',
    'Unit', 'Task', 'TaskOption', 'IO', 'IOEither',
    # tests
    'Mock', 'MockPostsClient', 'MockAuthClient', 'Fake', 'Matcher',
    # Appwrite SDKs (named, not defined, by this project)
    'Client', 'Account', 'TablesDB', 'Storage', 'Realtime', 'Teams',
    'Functions', 'Messaging', 'Locale', 'Avatars', 'Users', 'Databases',
    'AppwriteException', 'Row', 'RowList', 'InputFile', 'ID', 'Query',
    'Permission', 'Role', 'Health', 'Tokens', 'Graphql', 'Sites',
    'VectorsDB', 'Embeddings', 'Presences', 'ExecutionMethod',
    'RealtimeSubscription', 'RealtimeMessage', 'Execution', 'User',
    'Session', 'Document',
    # package:crypto, used by the webhook recipe
    'Hmac',
    # placeholders used in prose
    'XClients', 'XException', 'Entity', 'Op', 'T', 'E', 'D', 'R', 'V', 'I',
    'P', 'L', 'ID', 'API', 'JWT', 'MFA', 'OAuth', 'OTP', 'SMS', 'URL',
    'JSON', 'YAML', 'CI', 'SDK', 'BLoC', 'UI', 'HTTP', 'IP', 'QR', 'TOTP',
    'VGV', 'README', 'TODO',
}

TYPE = re.compile(r'\b([A-Z][a-z0-9]+(?:[A-Z][A-Za-z0-9]*)+|[A-Z][a-z]{3,}[A-Za-z0-9]*)\b')
CALL = re.compile(r'\.([a-z][A-Za-z0-9]{3,})\(')
CODE_SPAN = re.compile(r'`([^`\n]+)`')
FENCE = re.compile(r'^```')
APP_NAMES = re.compile(r'<!--\s*app-names:([^>]*)-->')

COMMON_WORDS = {
    'Read', 'Use', 'Write', 'When', 'The', 'This', 'That', 'Then', 'With',
    'Without', 'Each', 'Every', 'Some', 'None', 'Note', 'See', 'Also',
    'Pass', 'Call', 'Keep', 'Never', 'Always', 'Only', 'Prefer', 'Check',
    'Server', 'Client', 'Flutter', 'Dart', 'Appwrite', 'Example', 'Examples',
    'Contents', 'Limits', 'Supported', 'Failure', 'Failures', 'Returns',
    'True', 'False', 'Yes', 'Works', 'Done', 'Flow', 'Shape', 'Kind',
    'Guards',
}

# A string literal of a Dart snippet: a log line or a message, not API.
STRING = re.compile(r"r?'(?:[^'\\\n]|\\.)*'|r?\"(?:[^\"\\\n]|\\.)*\"")

# A reference this long must open with a Contents list, so that an agent that
# reads only its head still sees everything it holds.
CONTENTS_AFTER = 100
CLOSING = ('## Not supported / limits', '## See also')


def corpus() -> str:
    parts = []
    for root in ('packages', 'examples'):
        for path in (AWT / root).rglob('*'):
            if path.suffix in {'.dart', '.yaml', '.json'} and \
                    '.dart_tool' not in path.parts and 'build' not in path.parts:
                try:
                    parts.append(path.read_text(encoding='utf-8'))
                except (UnicodeDecodeError, OSError):
                    pass
    return '\n'.join(parts)


def names(text: str):
    in_code = False
    for number, line in enumerate(text.splitlines(), 1):
        if FENCE.match(line.strip()):
            in_code = not in_code
            continue
        chunks = [STRING.sub("''", line)] if in_code else CODE_SPAN.findall(line)
        for chunk in chunks:
            if chunk.lstrip().startswith(('//', '#')) and in_code:
                continue
            for match in TYPE.finditer(chunk):
                yield number, match.group(1)
            for match in CALL.finditer(chunk):
                yield number, match.group(1)


def frontmatter_problems() -> list[str]:
    """What Claude's skill loader would refuse or cut in the frontmatter."""
    text = (SKILL / 'SKILL.md').read_text(encoding='utf-8')
    head = text.split('---', 2)[1] if text.startswith('---') else ''
    name = re.search(r'^name: (.*)$', head, re.M)
    description = re.search(r'^description: (.*)$', head, re.M)
    problems = []
    if not name or not re.fullmatch(r'[a-z0-9-]{1,64}', name.group(1).strip()):
        problems.append('SKILL.md: name must be 1-64 lowercase letters, '
                        'digits and hyphens')
    if not description:
        problems.append('SKILL.md: no description')
    elif len(description.group(1)) > 1024:
        problems.append(f'SKILL.md: description has '
                        f'{len(description.group(1))} characters, over 1024')
    return problems


def main() -> int:
    known = corpus()
    unknown = frontmatter_problems()
    files = [SKILL / 'SKILL.md', *sorted((SKILL / 'references').glob('*.md'))]
    for file in files:
        text = file.read_text(encoding='utf-8')
        seen = {name for match in APP_NAMES.finditer(text)
                for name in match.group(1).split()}
        for number, name in names(text):
            if name in ALLOWED or name in COMMON_WORDS or name in seen:
                continue
            seen.add(name)
            # A failure variant may be written as its suffix (`TooLarge` for
            # `UploadFileTooLarge`), so a name may end a longer one.
            if not re.search(re.escape(name) + r'\b', known):
                unknown.append(f'{file.relative_to(SKILL)}:{number} {name}')
    for file in files[1:]:
        text = file.read_text(encoding='utf-8')
        name = file.relative_to(SKILL)
        if len(text.splitlines()) > CONTENTS_AFTER and '## Contents' not in text:
            unknown.append(f'{name}: longer than {CONTENTS_AFTER} lines '
                           'and has no "## Contents"')
        for heading in CLOSING:
            if heading not in text:
                unknown.append(f'{name}: has no "{heading}" section')
    for line in unknown:
        print(line)
    print(f'{len(unknown)} unknown name(s) or shape problem(s) in '
          f'{len(files)} file(s)',
          file=sys.stderr)
    return 1 if unknown else 0


if __name__ == '__main__':
    sys.exit(main())
