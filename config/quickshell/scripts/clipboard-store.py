#!/usr/bin/python
"""The clipboard's history, for the shell's clipboard menu.

`wl-paste --watch` runs this at every change to the clipboard, and it keeps
what was copied: text and pictures, newest first, in a directory that only the
user can read. What a password manager marks as secret is left out. Text that
reads as code is also kept as a listing, its words marked by kind, for the menu
to show in colour; that needs Pygments, and goes without colour for want of it.

    clipboard-store.py              keep what is on the clipboard now
    clipboard-store.py forget ID    drop one entry
    clipboard-store.py clear        drop them all
    clipboard-store.py relist       say again which of the text is code

The directory is ~/.local/state/workbench/clipboard, or $WORKBENCH_CLIPBOARD.
Each entry is a file there, and `index.json` lists them for the menu.
"""

import fcntl
import hashlib
import html
import json
import os
import re
import struct
import subprocess
import sys
import textwrap
import time
from pathlib import Path

# How many entries are kept, and the most one of each kind may weigh.
KEEP = 200
TEXT_MOST = 1 << 20
IMAGE_MOST = 32 << 20
# How much of a text the index carries, to be listed and searched.
LISTED = 2000

# How much of a piece of code its listing holds.
LISTED_LINES = 60
LISTED_WIDTH = 160

TEXT = ["text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING", "TEXT"]
# The pictures the menu can show, with the ending each is kept under.
IMAGES = {
    "image/png": "png",
    "image/jpeg": "jpg",
    "image/webp": "webp",
    "image/gif": "gif",
    "image/bmp": "bmp",
    "image/svg+xml": "svg",
}


# What a line of each language tends to look like. The names are Pygments' own.
SIGNS = {
    "python": [
        r"^\s*(async )?def \w+\(.*",
        r"^\s*class \w+(\(.*\))?:\s*$",
        r"^\s*(from [\w.]+ )?import [\w., *()]+$",
        r"^\s*(if|elif|else|for|while|with|try|except|finally)\b.*:\s*(#.*)?$",
        r"\bself\.\w+",
        r"^\s*@\w[\w.]*(\(.*\))?\s*$",
        r"\b(print|len|range|isinstance|enumerate|open|str|int|dict|list|set|tuple)\(",
        r"\b(None|True|False)\b|\blambda\b.*:",
        r"^\s*return\b|^\s*(raise|yield|pass|assert)\b",
        r"\bfor \w+(, ?\w+)* in \S|\bif .+ else \S|\b(and|or|not) \w+[\w.]*[(\[]",
        r"\bf[\"'][^\"']*\{|\"{3}|'{3}|\b__\w+__\b",
        r"\.(append|items|keys|values|join|format|startswith|endswith|strip|split|get|update|read_text)\(",
    ],
    "javascript": [
        r"\b(const|let|var) [\w${}\[\], ]+\s*=",
        r"=>",
        r"\bfunction\b\s*\*?\s*\w*\s*\(",
        r"\b(console|document|window|process|module|JSON|Math|Object|Array|Promise)\.\w+",
        r"^\s*(import|export)\b.*(\bfrom\b|\{|\bdefault\b|['\"];?$)",
        r"\brequire\(['\"]",
        r"===|!==",
        r"\b(async|await|typeof|undefined|null)\b",
        r"^\s*(if|for|while|switch|catch)\s*\(.*\)\s*\{?\s*$|^\s*\}\s*else\b",
    ],
    "typescript": [
        r":\s*(string|number|boolean|void|any|unknown|never)\b(\[\])?",
        r"^\s*(export )?(interface|type|enum|declare) \w+",
        r"\b(public|private|protected|readonly) \w+\s*[:(]",
        r"\bas (const|unknown|any|\w+\[\])\b|<\w+(, ?\w+)*>\(",
        r"\bimplements \w+|\bkeyof \b|\bRecord<|\bPromise<",
    ],
    "rust": [
        r"\bfn \w+\s*[(<]",
        r"\blet (mut )?\w+",
        r"^\s*(pub(\(\w+\))? )?(struct|enum|impl|trait|mod|use|const|static) ",
        r"\)\s*->\s*[\w&<(\[]",
        r"\b\w+!\(",
        r"&(mut |'\w+ |str\b|self\b)|\bSelf\b",
        r"\b(Some|None|Ok|Err|Vec|String|Option|Result|Box)\b(::|\(|<)?",
        r"^\s*#!?\[\w+",
        r"\bmatch \w+.*\{\s*$|=>",
    ],
    "go": [
        r"^\s*func (\(\w+ \*?[\w.]+\) )?\w*\(",
        r"^package \w+\s*$",
        r"\w+(, \w+)* :=",
        r"\b(fmt|os|strings|errors|http|context|time)\.\w+",
        r"^\s*import (\(|\")",
        r"\berr [!=]= nil\b",
        r"\b(chan|defer|go func|interface\{\}|map\[\w+\]|\[\]\w+)\b",
        r"^\s*type \w+ (struct|interface)\b",
    ],
    "c": [
        r"^\s*#\s*(include|define|ifdef|ifndef|if|endif|pragma)\b",
        r"\b(int|void|char|float|double|long|unsigned|size_t|bool|u?int\d+_t)\s+\**\w+\s*[(=;,)\[]",
        r"\b(printf|fprintf|malloc|calloc|free|memcpy|strlen|sizeof)\s*\(",
        r"\w->\w",
        r"^\s*(static|const|extern|typedef|struct|enum|union)\b",
        r"\bNULL\b|\breturn [\w()*-]+;",
        r";\s*(//.*|/\*.*)?$",
    ],
    "cpp": [
        r"\bstd::\w+",
        r"^\s*#\s*include\s*<\w+>",
        r"\b(template\s*<|namespace \w+|nullptr|constexpr|noexcept|override)\b",
        r"^\s*(class|struct) \w+\s*(:|\{|$)|^\s*(public|private|protected):",
        r"\bauto&? \w+\s*[=:]|\w+::\w+\(",
        r"(cout|cerr|cin)\s*(<<|>>)",
    ],
    "java": [
        r"\b(public|private|protected)\s+(static\s+)?(final\s+)?[\w<>\[\], ]+\s+\w+\s*[(={;]",
        r"^\s*(public |abstract |final )*(class|interface|enum|record) \w+",
        r"\bSystem\.(out|err)\.\w+\(",
        r"^\s*(import|package) [\w.]+(\.\*)?;",
        r"\bnew \w+(<.*>)?\(|@Override|\bthrows \w+",
        r"\b(String|Integer|List|Map|Optional)(<[\w<>, ]+>)? \w+",
    ],
    "bash": [
        r"^#!.*\b(ba|z|da)?sh\b",
        r"^\s*(sudo|cd|ls|echo|export|source|grep|sed|awk|curl|wget|git|pacman|yay|paru|systemctl|journalctl|docker|kubectl|npm|pnpm|yarn|pip|uv|cargo|make|chmod|chown|mkdir|rm|cp|mv|cat|tar|kill|pkill|ssh|scp|rsync|find|xargs|hyprctl|qs|ln|touch|tee|apt|brew) [\w./~\"'$-]",
        r"\$\(|\$\{\w|\"\$\w+\"|\$[A-Z_]{2,}\b|\$[0-9@?#*]",
        r"(^|\s)(&&|\|\|)(\s|$)|\s\|\s*\w+|\s\\$|\s[12]?>>?\s*[\w/&.]",
        r"^\s*(if|elif|while|until) .*;\s*(then|do)\s*$|^\s*(then|else|fi|do|done|esac)\s*$|^\s*for \w+ in ",
        r"^\s*\w+=(\"|'|\$|\w)[^ ]*\s*$|^\s*\w+\(\)\s*\{",
        r"\[\[? .+ \]\]?|^\s*(set -[euxo]+|local \w+=|case .* in)\b",
    ],
    "fish": [
        r"^#!.*\bfish\b",
        r"^\s*set (-\w+ |--\w+ )*\w+( |$)",
        r"^\s*function [\w-]+",
        r"^\s*end\s*$",
        r"^\s*(else if|switch|case|while|if (test|not|set|command|string|status|contains)) ",
        r"^\s*(abbr|alias|bind|fish_add_path|set_color|status|string|funcsave|complete) ",
        r"\(\w[\w-]* [^()]*\)|\$argv\b",
    ],
    "lua": [
        r"\blocal \w+(\s*,\s*\w+)*\s*(=|$)|\blocal function\b",
        r"\bfunction\b.*\)\s*$",
        r"^\s*end[,)]*\s*$",
        r"\b(then|do)\s*$|^\s*(elseif|else)\b",
        r"\bnil\b|~=|\.\.\s|\bipairs\(|\bpairs\(",
        r"^\s*--|\s--\s",
        r"\brequire\s*\(?['\"]|\w+:\w+\(",
    ],
    "sql": [
        r"(?i)\bselect\b.+\bfrom\b|^\s*(?i:select)\b",
        r"(?i)\b(insert into|update \w+ set|delete from|create (or replace )?(table|view|index|function)|alter table|drop table)\b",
        r"(?i)^\s*(from|where|group by|order by|having|limit|union( all)?|(inner|left|right|full|cross)?\s*join)\b",
        r"(?i)\b(count|sum|avg|min|max|coalesce)\(|\bas \w+,?\s*$|\bon \w+\.\w+ = ",
    ],
    "html": [
        r"(?i)<!doctype html|</?(html|head|body|div|span|script|style|table|ul|ol|li|section|nav|header|footer|button|form|input|img|a|p|h[1-6])\b[^>]*>",
        r"<\w[\w-]*(\s+[\w:@.-]+(=(\"[^\"]*\"|'[^']*'|\{[^}]*\}))?)+\s*/?>",
        r"</[\w-]+>\s*$",
    ],
    "xml": [
        r"^<\?xml\b",
        r"^\s*<[\w:.-]+(\s+[\w:.-]+=\"[^\"]*\")*\s*/?>\s*$",
        r"^\s*</[\w:.-]+>\s*$",
        r"^\s*<([\w:.-]+)[^>]*>[^<]*</\1>\s*$",
    ],
    "json": [
        r"^\s*\"[^\"]+\"\s*:\s*(\"|-?\d|\{|\[|true\b|false\b|null\b)",
        r"^\s*[\]}]+,?\s*$",
        r"^\s*[\[{]\s*$",
    ],
    "css": [
        r"^\s*[\w.#:\[\]=\"'\s,>+~*()@&-]+\{\s*$",
        r"^\s*[\w.#:\[\]=\"'\s,>+~*()@&-]+\{\s*[\w-]+\s*:[^{}]*\}",
        r"^\s*[\w-]+\s*:\s*[^;{}]+;\s*$",
        r"@(media|import|keyframes|font-face|define-color|supports)\b",
        r"\b\d*\.?\d+(px|rem|em|vh|vw|ms|deg)\b|#[0-9a-fA-F]{3,8}\b|\b(rgba?|hsla?|var|calc)\(",
        r"^\s*\}\s*$",
    ],
    "yaml": [
        r"^\s*[\w.\"'/-]+:(\s+[^\s].*)?$",
        r"^\s*- [\w\"'{\[]",
        r"^---\s*$",
        r"^\s*[\w.-]+:\s*[|>][+-]?\s*$",
        r"^\s*#\s|\s#\s",
    ],
    "toml": [
        r"^\s*\[\[?[\w.\"' -]+\]\]?\s*(#.*)?$",
        r"^\s*[\w.\"-]+\s*=\s*(\"|'|\[|\{|\d|true\b|false\b)",
        r"^\s*#\s",
    ],
    "qml": [
        r"^\s*import (Qt\w*|Quickshell|qs)\b[\w.]*",
        r"^\s*(readonly |required |default )*property \w+ \w+",
        r"^\s*[A-Z]\w*(\.[A-Z]\w*)?\s*\{\s*$",
        r"^\s*(id|anchors(\.\w+)*|width|height|color|text|visible|model|source|font\.\w+|radius|spacing|x|y): ",
        r"^\s*(on[A-Z]\w+|function \w+\(.*\))\s*[:{]",
        r"^\s*(pragma \w+|signal \w+)",
    ],
    "diff": [
        r"^@@ -\d+(,\d+)? \+\d+(,\d+)? @@",
        r"^(\+\+\+|---) [\w./\"]",
        r"^diff --git ",
        r"^index [0-9a-f]+\.\.[0-9a-f]+",
    ],
    "nix": [
        r"^\s*\{[\w\s,.?]*\}:\s*$|^\s*(let|in)\s*$",
        r"\b(pkgs|lib|config|stdenv)\.\w+",
        r"^\s*[\w.\"-]+\s*=\s*.*;\s*$",
        r"\b(mkDerivation|mkOption|mkIf|fetchFromGitHub|with pkgs;|inherit \w+)",
    ],
}
SIGNS = {name: [re.compile(sign) for sign in signs] for name, signs in SIGNS.items()}
# Languages whose lines look much like notes, lists and headed paragraphs, and
# which need more of their signs before a text is taken for them.
LOOSE = {"yaml", "toml", "bash", "css", "sql"}
# A script says what runs it.
RUNNERS = {"python": "python", "node": "javascript", "lua": "lua", "fish": "fish", "sh": "bash", "ruby": "ruby", "perl": "perl"}
MARKS = set("{}[]()<>=;:+*/&|!$#@\\_\"'`%^~")


def prose(line):
    """Whether a line reads as a sentence: mostly words, and a good few."""
    words = line.split()
    plain = [word for word in words if re.fullmatch(r"[A-Za-z'’-]+[.,;:!?]?", word)]
    return len(words) >= 6 and len(plain) >= 0.85 * len(words)


# What a line of code in any language tends to have: a bracket or a semicolon
# at its end, a value given to a name, or something called. An item of a list
# is none of them.
CODED = re.compile(r"([{}\[\](;]|\)|=>|->|\\)\s*$|^\s*[\w.\[\]\"'$-]+\s*[-+*/|&^%:]?=\s*\S|\w\((\S.*)?\)|\w\.\w+\(")
ITEM = re.compile(r"\s*([-*+]|\d+[.)]) ")


def shaped(lines):
    """Whether lines are laid out as code is, whatever the language."""
    if len(lines) < 2:
        return False
    inked = sum(len(line.replace(" ", "")) for line in lines)
    marked = sum(1 for line in lines for letter in line if letter in MARKS) / max(1, inked)
    coded = sum(1 for line in lines if CODED.search(line) and not ITEM.match(line)) / len(lines)
    said = sum(1 for line in lines if prose(line)) / len(lines)
    return said <= 0.25 and marked >= 0.06 and coded >= 0.5


def language(text):
    """The language a text is written in: a name of Pygments', "" for code in
    one that is not known, and None for what is not code at all."""
    lines = [line.rstrip() for line in text.splitlines() if line.strip()]
    # A short line shows whole in the list as it is.
    if not lines or (len(lines) < 2 and len(text) <= 80):
        return None
    whole = text.strip()
    if whole[0] in "{[" and whole[-1] in "}]":
        try:
            json.loads(whole)
            return "json"
        except ValueError:
            pass
    if lines[0].startswith("#!"):
        for runner, name in RUNNERS.items():
            if re.search(rf"\b{runner}[\d.]*\b", lines[0]):
                return name
    said = sum(1 for line in lines if prose(line)) / len(lines)
    if said > 0.5:
        return None

    best, most = None, 0
    likely, near = None, 0
    for name, signs in SIGNS.items():
        seen = 0
        held = set()
        for sign in signs:
            found = [at for at, line in enumerate(lines) if sign.search(line)]
            if found:
                seen += 1
                held.update(found)
        share = len(held) / len(lines)
        need = 3 if name in LOOSE else 2
        if len(lines) == 1:
            need += 1
        # Two signs over a fair share of the lines; or, for a language that
        # is not easily mistaken, one sign over most of them.
        if name in LOOSE:
            found = seen >= need and share >= 0.6
        else:
            found = (seen >= need and share >= 0.3) or (len(lines) > 1 and seen >= 1 and share >= 0.6)
        weight = seen + 3 * share
        if seen and name not in LOOSE and weight > near:
            likely, near = name, weight
        if not found:
            continue
        if weight > most:
            best, most = name, weight
    # TypeScript is JavaScript with types, and C++ is C with more: either is
    # found by the plainer one's signs and its own.
    if best in ("javascript", "c"):
        other = "typescript" if best == "javascript" else "cpp"
        if sum(1 for sign in SIGNS[other] if any(sign.search(line) for line in lines)) >= 2:
            best = other
    if best is not None:
        return best
    # Laid out as code, with too little to say in what: the language it shows
    # any sign of, if there is one.
    return (likely or "") if shaped(lines) else None


# The kinds of word a listing tells apart, by a letter each.
def kinds():
    from pygments.token import Token

    return [
        (Token.Comment, "c"),
        (Token.Keyword.Constant, "b"),
        (Token.Keyword, "k"),
        (Token.Operator.Word, "k"),
        (Token.Literal.String, "s"),
        (Token.Literal.Number, "n"),
        (Token.Name.Function, "f"),
        (Token.Name.Class, "f"),
        (Token.Name.Decorator, "f"),
        (Token.Name.Tag, "k"),
        (Token.Name.Attribute, "f"),
        (Token.Name.Builtin, "b"),
        (Token.Name.Constant, "b"),
        (Token.Generic.Inserted, "s"),
        (Token.Generic.Deleted, "d"),
        (Token.Generic.Heading, "c"),
        (Token.Generic.Subheading, "k"),
    ]


# What code in any language has: comments, strings and numbers.
PLAIN = re.compile(
    r"""(?P<c>(?:^|(?<=\s))(?://|#\s).*$)|(?P<s>"(?:\\.|[^"\\\n])*"|(?<!\w)'(?:\\.|[^'\\\n])*')|(?P<n>\b\d+(?:\.\d+)?\b)""",
    re.M,
)


def plain(shown):
    """Code as runs of a kind, told apart without knowing its language."""
    runs = []
    at = 0
    for found in PLAIN.finditer(shown):
        if found.start() > at:
            runs.append(["", shown[at : found.start()]])
        runs.append([found.lastgroup, found.group()])
        at = found.end()
    runs.append(["", shown[at:]])
    return runs


def listing(text, name):
    """The start of a piece of code as HTML, with each run of words of a kind
    in a span of that kind's class, and the language's name as it is written.
    It is set out to be read: brought to the margin if it was copied from
    inside something, and opened out if it is JSON on one line."""
    shown = textwrap.dedent(text.expandtabs(4)).strip("\n")
    if name == "json" and "\n" not in shown:
        try:
            shown = json.dumps(json.loads(shown), indent=2, ensure_ascii=False)
        except ValueError:
            pass
    shown = "\n".join(line[:LISTED_WIDTH] for line in shown.split("\n")[:LISTED_LINES])
    # A language that is not known is not guessed at: of some hundreds, the
    # guess for a few lines is seldom a likely one.
    runs = None
    title = ""
    if name:
        try:
            from pygments.lexers import get_lexer_by_name

            lexer = get_lexer_by_name(name)
            told = kinds()
            runs = []
            for token, value in lexer.get_tokens(shown):
                kind = next((letter for family, letter in told if token in family), "")
                if runs and runs[-1][0] == kind:
                    runs[-1][1] += value
                else:
                    runs.append([kind, value])
            title = lexer.name
        except Exception:
            runs = None
            title = name.capitalize()
    if runs is None:
        runs = plain(shown)
    parts = []
    for kind, value in runs:
        value = html.escape(value, quote=False)
        parts.append(f'<span class="{kind}">{value}</span>' if kind else value)
    return "".join(parts).rstrip("\n"), title


def home():
    named = os.environ.get("WORKBENCH_CLIPBOARD")
    if named:
        return Path(named)
    state = os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state"
    return Path(state) / "workbench/clipboard"


def load(store):
    try:
        entries = json.loads((store / "index.json").read_text())
    except (OSError, ValueError):
        return []
    return entries if isinstance(entries, list) else []


def save(store, entries):
    fresh = store / "index.json.new"
    fresh.write_text(json.dumps(entries, ensure_ascii=False))
    os.replace(fresh, store / "index.json")


def drop(store, entry):
    for kept in ("file", "listing"):
        try:
            (store / entry[kept]).unlink()
        except (OSError, KeyError):
            pass


def paste(*options):
    """What `wl-paste` gives, or None if it gives nothing in good time."""
    try:
        done = subprocess.run(
            ["wl-paste", *options],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=10,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    return done.stdout if done.returncode == 0 else None


def extent(data):
    """A picture's width and height from its first bytes, or 0 and 0."""
    try:
        if data[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", data[16:24])
        if data[:6] in (b"GIF87a", b"GIF89a"):
            return struct.unpack("<HH", data[6:10])
        if data[:2] == b"BM":
            width, height = struct.unpack("<ii", data[18:26])
            return width, abs(height)
        if data[:2] == b"\xff\xd8":
            at = 2
            while at + 9 < len(data):
                if data[at] != 0xFF:
                    at += 1
                    continue
                marker = data[at + 1]
                # A frame header, which is not a table that shares its range.
                if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
                    height, width = struct.unpack(">HH", data[at + 5 : at + 9])
                    return width, height
                if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
                    at += 2
                else:
                    at += 2 + struct.unpack(">H", data[at + 2 : at + 4])[0]
    except (struct.error, IndexError):
        pass
    return 0, 0


def copied():
    """The clipboard as an entry and its bytes, or None for what is not kept."""
    # Empty, cleared, or marked as a secret by whoever copied it.
    if os.environ.get("CLIPBOARD_STATE", "data") != "data":
        return None
    listed = paste("--list-types")
    if listed is None:
        return None
    offered = listed.decode(errors="replace").split()

    # Text wherever there is some: a picture offered beside it is a rendering
    # of the same thing.
    for mime in TEXT:
        if mime not in offered:
            continue
        data = paste("--no-newline", "--type", mime)
        if data is None or len(data) > TEXT_MOST:
            return None
        text = data.decode(errors="replace")
        if not text.strip():
            return None
        return {
            "kind": "text",
            "mime": "text/plain",
            "ending": "txt",
            "text": text[:LISTED],
            "chars": len(text),
            "lines": text.rstrip("\n").count("\n") + 1,
        }, data

    for mime, ending in IMAGES.items():
        if mime not in offered:
            continue
        data = paste("--type", mime)
        if not data or len(data) > IMAGE_MOST:
            return None
        width, height = extent(data)
        return {
            "kind": "image",
            "mime": mime,
            "ending": ending,
            "width": width,
            "height": height,
        }, data
    return None


def list_code(store, entry, text):
    """Keeps a listing beside an entry whose text is code, and none otherwise."""
    written = language(text)
    if written is None:
        try:
            (store / entry.pop("listing")).unlink()
        except (OSError, KeyError):
            pass
        entry.pop("language", None)
        return
    marked, title = listing(text, written)
    entry.update(listing=f"{entry['id']}.html", language=title)
    (store / entry["listing"]).write_text(marked)


def relist(store):
    """Goes over the text kept already, as after a change to what counts as code."""
    entries = load(store)
    for entry in entries:
        if entry.get("kind") != "text":
            continue
        try:
            list_code(store, entry, (store / entry["file"]).read_text(errors="replace"))
        except (OSError, KeyError):
            pass
    save(store, entries)


def keep(store):
    found = copied()
    if found is None:
        return
    entry, data = found
    ending = entry.pop("ending")
    name = hashlib.sha256(entry["kind"].encode() + b"\0" + data).hexdigest()[:20]
    entry.update(id=name, file=f"{name}.{ending}", bytes=len(data), at=int(time.time()))

    entries = load(store)
    # Copied again: it goes back to the top. At the top already, it is the
    # watcher starting over, and nothing has happened.
    if entries and entries[0].get("id") == name:
        return
    if entry["kind"] == "text":
        list_code(store, entry, data.decode(errors="replace"))
    entries = [entry] + [old for old in entries if old.get("id") != name]
    (store / entry["file"]).write_bytes(data)
    for old in entries[KEEP:]:
        drop(store, old)
    save(store, entries[:KEEP])


def forget(store, name):
    entries = load(store)
    for entry in entries:
        if entry.get("id") == name:
            drop(store, entry)
    save(store, [entry for entry in entries if entry.get("id") != name])


def clear(store):
    for entry in load(store):
        drop(store, entry)
    save(store, [])


def main(arguments):
    # What the watcher holds out is let go: the clipboard is asked again, for
    # the kind that is wanted.
    if not sys.stdin.isatty():
        nothing = os.open(os.devnull, os.O_RDONLY)
        os.dup2(nothing, 0)
        os.close(nothing)
    os.umask(0o077)
    store = home()
    store.mkdir(parents=True, exist_ok=True)
    store.chmod(0o700)
    with open(store / "lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if not arguments:
            keep(store)
        elif arguments[0] == "forget" and len(arguments) == 2:
            forget(store, arguments[1])
        elif arguments == ["clear"]:
            clear(store)
        elif arguments == ["relist"]:
            relist(store)
        else:
            sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
