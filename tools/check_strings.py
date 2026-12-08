"""Fails when user-facing text is hardcoded in UI code, or when the ARB files are out of step.

Rules
  1. In lib/widgets, lib/screens, lib/app and lib/game, a string literal that contains letters must not
     be passed to Text(...) or to a user-facing named argument (label, title, subtitle, hint, message,
     semanticLabel, tooltip, placeholder, body, text, actionLabel, dismissLabel, barrierLabel,
     description, rewardLabel). Strings made only of interpolations and symbols are allowed.
     A line ending in `// l10n-ok: <reason>` is exempt.
  2. Every key in lib/l10n/app_en.arb is used somewhere in lib (outside lib/l10n/gen).
  3. Every other lib/l10n/app_<code>.arb has exactly the keys and placeholders of app_en.arb.
"""
import json
import pathlib
import re
import sys

APP = pathlib.Path(__file__).resolve().parent.parent / "app"
LIB = APP / "lib"
UI_DIRS = ["widgets", "screens", "app", "game"]
ARGS = (
    "label|title|subtitle|hint|message|semanticLabel|tooltip|placeholder|body|text|"
    "actionLabel|dismissLabel|barrierLabel|description|rewardLabel"
)
LITERAL = r"""(?:r?'(?:[^'\\\n]|\\.)*'|r?"(?:[^"\\\n]|\\.)*")"""
PATTERNS = [
    re.compile(r"\bText\(\s*(" + LITERAL + ")"),
    re.compile(r"\b(?:" + ARGS + r")\s*:\s*(" + LITERAL + ")"),
]
errors = []


def has_words(literal: str) -> bool:
    body = literal.lstrip("r")[1:-1]
    body = re.sub(r"\$\{[^}]*\}?", "", body)
    body = re.sub(r"\$[A-Za-z_][A-Za-z0-9_]*", "", body)
    body = re.sub(r"\\[nrt$'\"\\]", "", body)
    return re.search(r"[A-Za-z\u00C0-\uFFFF]", body) is not None


for sub in UI_DIRS:
    for path in sorted((LIB / sub).rglob("*.dart")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if "l10n-ok" in line or line.lstrip().startswith("//"):
                continue
            for pattern in PATTERNS:
                for match in pattern.finditer(line):
                    if has_words(match.group(1)):
                        errors.append(f"{path.relative_to(APP)}:{number}: hardcoded text {match.group(1)}")

arb_dir = LIB / "l10n"
en = json.loads((arb_dir / "app_en.arb").read_text(encoding="utf-8"))
keys = {k for k in en if not k.startswith("@")}
source = "".join(
    p.read_text(encoding="utf-8")
    for p in LIB.rglob("*.dart")
    if "l10n/gen" not in p.as_posix()
)
for key in sorted(keys):
    if not re.search(r"\b" + re.escape(key) + r"\b", source):
        errors.append(f"l10n/app_en.arb: key '{key}' is never used")


def placeholders(text: str) -> set:
    return set(re.findall(r"\{([A-Za-z_][A-Za-z0-9_]*)[,}]", text))


for other in sorted(arb_dir.glob("app_*.arb")):
    if other.name == "app_en.arb":
        continue
    data = json.loads(other.read_text(encoding="utf-8"))
    mine = {k for k in data if not k.startswith("@")}
    for key in sorted(keys - mine):
        errors.append(f"{other.name}: missing key '{key}'")
    for key in sorted(mine - keys):
        errors.append(f"{other.name}: extra key '{key}'")
    for key in sorted(keys & mine):
        if placeholders(en[key]) != placeholders(data[key]):
            errors.append(f"{other.name}: placeholders of '{key}' differ from English")

if errors:
    print("\n".join(errors))
    print(f"\n{len(errors)} problem(s)")
    sys.exit(1)
print(f"strings ok: {len(keys)} keys, UI code free of hardcoded text")
