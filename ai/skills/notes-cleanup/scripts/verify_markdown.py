#!/usr/bin/env python3
"""Check Markdown notes before calling a notes-cleanup or notes-build pass done.

Checks per file:
- renders with markdown-it: flags accidental code blocks, unescaped tag-like
  text and non-breaking spaces
- every Obsidian heading link ([[#Heading]] or [[#Heading|alias]]) matches a
  real heading in the same file

Usage (shared by both notes skills; call it by its path next to this file):
    uv run --with markdown-it-py python3 verify_markdown.py <file> [<file> ...]
Without uv:
    python3 -m venv "${TMPDIR:-/tmp}/mdtest" && "${TMPDIR:-/tmp}/mdtest/bin/pip" install --quiet markdown-it-py
    "${TMPDIR:-/tmp}/mdtest/bin/python3" verify_markdown.py <file> ...

Prints nothing for a clean file; exits 1 if any file has a finding.
"""
import re
import sys
from pathlib import Path

try:
    from markdown_it import MarkdownIt
except ImportError:
    sys.exit(
        "markdown-it-py not installed. Run:\n"
        "  uv run --with markdown-it-py python3 " + sys.argv[0] + " <file> ..."
    )

KNOWN_TAGS = {
    "<ul>", "<li>", "<ol>", "<p>", "<strong>", "<em>", "<code>", "<a>",
    "<br>", "<hr>", "<h1>", "<h2>", "<h3>", "<h4>", "<h5>", "<h6>",
    "<blockquote>",
}


HEADING = re.compile(r"^#{1,6}\s+(.+?)\s*#*\s*$", re.MULTILINE)
# [[#Target]] or [[#Target|alias]]; the target ends at | or ]]
HEADING_LINK = re.compile(r"\[\[#([^\]|]+)")


def check(path: Path) -> bool:
    """Print findings for one file; return True if it is clean."""
    findings = 0
    md = MarkdownIt("commonmark")
    text = path.read_text(encoding="utf-8")
    html = md.render(text)

    if "<pre>" in html:
        print(f"{path} -> check: accidental code block, or an intentional fenced block?")
        findings += 1

    suspicious = [
        s for s in re.findall(r"<[a-zA-Z][a-zA-Z0-9_+-]*>(?!</)", html)
        if s.lower() not in KNOWN_TAGS
    ]
    if suspicious:
        print(f"{path} -> unescaped tag-like content: {suspicious}")
        findings += 1

    if "\xa0" in text:
        print(f"{path} -> non-breaking spaces: {text.count(chr(0xa0))}")
        findings += 1

    headings = {h.strip() for h in HEADING.findall(text)}
    missing = sorted({l.strip() for l in HEADING_LINK.findall(text)} - headings)
    for target in missing:
        print(f"{path} -> heading link without matching heading: [[#{target}]]")
    findings += len(missing)

    return findings == 0


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("Usage: verify_markdown.py <file> [<file> ...]")
    results = [check(Path(arg)) for arg in sys.argv[1:]]
    sys.exit(0 if all(results) else 1)
