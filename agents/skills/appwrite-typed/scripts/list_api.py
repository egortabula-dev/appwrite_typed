#!/usr/bin/env python3
"""Lists what a generated package offers, without reading its sources.

Usage, from anywhere:
    python3 <AWT>/agents/skills/appwrite-typed/scripts/list_api.py <dir>
    python3 <AWT>/agents/skills/appwrite-typed/scripts/list_api.py <dir> --failures SignIn

<dir> is a generated package or any folder that holds some (an application,
its `packages/`). Without options it prints every client class with its
constructors (the SDK services each needs: `Realtime` when a table is
watched, `Teams` with teams) and public methods (and, in a function package,
the routes to implement): name, return type and parameters. With `--failures <text>` it prints the variants of every sealed failure family whose name contains
<text> (`GetPost`, `SignIn`, `UploadFile`), looking in <dir> and in the
runtime cores of this checkout, where the families of account, files, teams
and presence live. Use that list to write an exhaustive `switch`.

Reads files only; `*.mapper.dart` and build output are skipped. Exits 2 when
<dir> is missing or holds no Dart file, 1 when nothing matched, else 0.
"""

from __future__ import annotations

import os
import pathlib
import re
import sys

AWT = pathlib.Path(__file__).resolve().parents[4]
# Folders that hold no generated client: tool caches, build output, tests.
SKIPPED_DIRS = {
    '.dart_tool', 'build', '.git', 'node_modules', 'test', 'ios', 'android',
    'macos', 'windows', 'linux', 'web',
}

CLASS = re.compile(
    r'^(?:(?:abstract|final|sealed|base|interface|mixin)\s+)*'
    r'(?:class|extension(?:\s+type)?|mixin|enum)\s+(\w+)[^{;]*\{', re.M)
# A public member of a class: two spaces of indent, a return type that the
# generated clients use, a name, then `(` or a getter.
METHOD = re.compile(
    r'^  (?:static\s+)?'
    r'((?:TaskEither|Stream|ValueStream|Future|Uri|Option)\b[^;={}()]*?)\s+'
    r'(?:get\s+)?([a-z]\w*)\s*(\(|=>|\{)', re.M)
# A public constructor: `  [const|factory] Name(` or `  Name.named(`.
CONSTRUCTOR = re.compile(
    r'^  (?:const\s+|factory\s+)?([A-Z]\w*)(?:\.([a-z]\w*))?\s*\(', re.M)
VARIANT = re.compile(
    r'^(?:final\s+)?class\s+(\w+)\s+extends\s+(\w+)\b([^{]*)\{', re.M)
FIELD = re.compile(r'^  final\s+([^;=(]+?)\s+(\w+);', re.M)


def dart_files(root: pathlib.Path):
    # os.walk, so that build output and tool caches are never entered: in a
    # Flutter application they hold tens of thousands of files.
    for folder, folders, names in os.walk(root):
        folders[:] = sorted(
            name for name in folders if name not in SKIPPED_DIRS)
        for name in sorted(names):
            if not name.endswith('.dart') or name.endswith('.mapper.dart'):
                continue
            path = pathlib.Path(folder, name)
            try:
                yield path, path.read_text(encoding='utf-8')
            except (UnicodeDecodeError, OSError):
                continue


def closing(text: str, start: int) -> int:
    """The index after the bracket that closes the one at [start]."""
    depth = 0
    for index in range(start, len(text)):
        char = text[index]
        if char in '([{':
            depth += 1
        elif char in ')]}':
            depth -= 1
            if depth == 0:
                return index + 1
    return len(text)


def one_line(text: str) -> str:
    return re.sub(r'\s+', ' ', text).strip()


def parameters(text: str, start: int) -> str:
    body = text[start:closing(text, start)]
    # Defaults say little and make the line long.
    body = re.sub(r'\s*=\s*const [\w.<>]+\([\w.]*\)', '?', body)
    return (one_line(body).replace('({ ', '({').replace('( {', '({')
            .replace(', })', '})'))


def constructor_parameters(text: str, start: int, owner_at: int) -> str:
    """The parameters of a constructor, with `this._name` written as the
    caller passes it: the type of the field and its public name."""
    body = parameters(text, start)
    owner = text[owner_at:closing(text, text.index('{', owner_at))]

    def field(match: re.Match[str]) -> str:
        name = match.group(1)
        declared = re.search(
            r'^  final\s+([^;=]+?)\s+_?' + name + r';', owner, re.M)
        kind = one_line(declared.group(1)) + ' ' if declared else ''
        return kind + name

    return re.sub(r'\bthis\._?(\w+)', field, body)


def is_client(name: str) -> bool:
    return name.endswith(('Client', 'Clients', 'Operations', 'Routes'))


def clients(root: pathlib.Path) -> int:
    found = 0
    for path, text in dart_files(root):
        if '/lib/' not in path.as_posix():
            continue
        classes = [(m.start(), m.group(1)) for m in CLASS.finditer(text)]
        by_class: dict[str, list[str]] = {}
        # Constructors first: they say which SDK services a client needs
        # (a `Realtime` when the table is watched, `Teams` with teams).
        for match in CONSTRUCTOR.finditer(text):
            owner = [(at, name) for at, name in classes if at < match.start()]
            if not owner or owner[-1][1] != match.group(1) or \
                    not is_client(match.group(1)):
                continue
            name = match.group(1) + (
                f'.{match.group(2)}' if match.group(2) else '')
            by_class.setdefault(match.group(1), []).append(
                f'  {name}'
                f'{constructor_parameters(text, match.end() - 1, owner[-1][0])}'
                f'\n      -> (constructor)')
        for match in METHOD.finditer(text):
            owner = [name for at, name in classes if at < match.start()]
            if not owner or not is_client(owner[-1]):
                continue
            kind = match.group(3)
            signature = (parameters(text, match.end() - 1)
                         if kind == '(' else ' (getter)')
            by_class.setdefault(owner[-1], []).append(
                f'  {match.group(2)}{signature}\n'
                f'      -> {one_line(match.group(1))}')
        for name, methods in by_class.items():
            found += 1
            print(f'{name}  [{path.relative_to(root)}]')
            print('\n'.join(methods))
            print()
    return found


def failures(roots: list[pathlib.Path], wanted: str) -> int:
    families: dict[str, list[str]] = {}
    for root in roots:
        for _, text in dart_files(root):
            for match in VARIANT.finditer(text):
                name, family, rest = match.groups()
                if not family.endswith('Exception') or \
                        wanted.lower() not in family.lower():
                    continue
                body = text[match.end() - 1:closing(text, match.end() - 1)]
                fields = ', '.join(
                    f'{one_line(kind)} {field}'
                    for kind, field in FIELD.findall(body))
                shared = re.search(r'implements\s+([\w,\s]+)', rest)
                line = f'  {name}({fields})'
                if shared:
                    line += f'  implements {one_line(shared.group(1))}'
                variants = families.setdefault(family, [])
                if line not in variants:
                    variants.append(line)
    for family, variants in sorted(families.items()):
        print(f'{family}: {len(variants)} variants')
        print('\n'.join(variants))
        print()
    return len(families)


def main(arguments: list[str]) -> int:
    if not arguments or arguments[0] in {'-h', '--help'}:
        print(__doc__)
        return 0 if arguments else 2
    root = pathlib.Path(arguments[0]).expanduser().resolve()
    if not root.is_dir():
        print(f'No such directory: {root}', file=sys.stderr)
        return 2
    if next(dart_files(root), None) is None:
        print(f'No Dart files under {root}. Pass a generated package or the '
              'folder that holds the generated packages.', file=sys.stderr)
        return 2
    if len(arguments) >= 3 and arguments[1] == '--failures':
        found = failures([root, AWT / 'packages'], arguments[2])
        if not found:
            print(f'No failure family with `{arguments[2]}` in its name. '
                  'Families are named <Op><Model>Exception, such as '
                  'GetPostException; try a shorter text.', file=sys.stderr)
    elif len(arguments) == 1:
        found = clients(root)
        if not found:
            print('No generated client found. A client is a class named '
                  '...Client under lib/ of a generated package.',
                  file=sys.stderr)
    else:
        print('Usage: list_api.py <dir> [--failures <text>]', file=sys.stderr)
        return 2
    return 0 if found else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
