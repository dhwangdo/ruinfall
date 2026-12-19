"""Read-only RUINFALL project checks. Run with Python 3.10+ from any directory."""

from collections import defaultdict
from pathlib import Path
import os
import posixpath
import re
import sys
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[2]
SKIP = {"build", "work", "test_captures", "__pycache__", "node_modules"}
SOURCES = {".gd", ".gdshader", ".gdshaderinc", ".tscn", ".tres", ".godot", ".cfg", ".json", ".py", ".cmd"}
ASSETS = {".png", ".svg", ".webp", ".jpg", ".jpeg", ".ttf", ".otf", ".woff2",
          ".ogg", ".mp3", ".wav", ".json", ".tres"}
RESOURCE = re.compile(r"""["']res://([^"'%\n]+?\.[a-zA-Z0-9_]+)["']""")
UID = re.compile(r'uid://[a-z0-9]+')
LINK = re.compile(r"""\]\(\s*(<[^>]+>|(?:[^\s()]|\([^()]*\))+)(?:\s+["'][^"']*["'])?\s*\)""")
REFERENCE = re.compile(r"^ {0,3}\[[^\]]+\]:\s*(<[^>]+>|\S+)")
HEADING = re.compile(r"^ {0,3}#{1,6}\s+(.+)")


def project_files(root):
    """Include new files, skip local builds, private material and engine caches."""
    def raise_walk_error(error):
        raise error

    yield from root.glob("*.md")
    for folder in ("docs", "godot"):
        for base, dirs, names in os.walk(root / folder, onerror=raise_walk_error):
            dirs[:] = [d for d in dirs if not d.startswith(".") and d not in SKIP]
            for name in names:
                yield Path(base) / name


def markdown(text):
    anchors, links = set(), []
    fence = ""
    for n, line in enumerate(text.splitlines(), 1):
        stripped = line.lstrip()
        if fence:
            if stripped.startswith(fence) and not stripped.strip(fence[0]).strip():
                fence = ""
            continue
        marker = re.match(r"^(```+|~~~+)", stripped)
        if marker:
            fence = marker[1]
            continue
        heading = HEADING.match(line)
        if heading:
            title = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", heading[1])
            slug = re.sub(r"[^\w -]", "", title.lower().strip()).replace(" ", "-")
            anchor, i = slug, 0
            while anchor in anchors:
                i += 1
                anchor = f"{slug}-{i}"
            anchors.add(anchor)
        line = re.sub(r"(`+).*?\1", "", line)
        ref = REFERENCE.match(line)
        targets = [ref[1]] if ref else LINK.findall(line)
        for target in targets:
            target = target.strip("<>")
            if not re.match(r"(?:[a-zA-Z][\w+.-]*:|//)", target):
                links.append((n, target))
    return anchors, links


def broken_links(root, docs):
    count, errors = 0, []
    for name, (_, links) in docs.items():
        for n, target in links:
            count += 1
            path, _, fragment = target.partition("#")
            path = unquote(path.split("?")[0])
            dest = name
            if path:
                base = "" if path.startswith("/") else posixpath.dirname(name)
                dest = posixpath.normpath(posixpath.join(base, path.lstrip("/")))
            if dest == ".." or dest.startswith("../") or not (root / dest).exists():
                errors.append(f"{name}:{n} -> {target} (경로 없음)")
            elif fragment and dest in docs and unquote(fragment) not in docs[dest][0]:
                errors.append(f"{name}:{n} -> {target} (제목 없음)")
    return count, errors


def referenced(path, source, uids):
    # Ignore the asset's own .import declaration. Match Godot UID references separately.
    if path.name in source:
        return True
    meta = path.with_name(path.name + ".import")
    if meta.is_file() and uids.intersection(UID.findall(meta.read_text(encoding="utf-8"))):
        return True
    if path.suffix in {".ogg", ".mp3", ".wav"}:
        # game_audio.gd expands sample keys and numbered cues such as footstep_%d.
        key = re.sub(r"\d+$", "%d", path.stem)
        return any(f'"{s}"' in source or f"'{s}'" in source for s in (path.stem, key))
    return False


def audit(root):
    if not (root / "godot/project.godot").is_file() or not (root / "docs").is_dir():
        raise FileNotFoundError("godot/project.godot 또는 docs/를 찾지 못했습니다.")
    paths = {p.relative_to(root).as_posix(): p for p in sorted(project_files(root))}
    docs, code, assets = {}, [], []
    errors = defaultdict(list)
    for name, path in paths.items():
        ext = path.suffix.lower()
        if ext == ".md":
            docs[name] = markdown(path.read_text(encoding="utf-8-sig"))
        if not name.startswith("godot/"):
            continue
        if ext in {".uid", ".import"} and name[:-len(ext)] not in paths:
            errors[ext].append(name)
        if name.startswith("godot/assets/") and ext in ASSETS:
            assets.append(path)
        if ext not in SOURCES or path == Path(__file__).resolve():
            continue
        text = path.read_text(encoding="utf-8-sig")
        code.append(text)
        for n, line in enumerate(text.splitlines(), 1):
            if line.lstrip().startswith(("#", ";", "//")):
                continue
            for resource in RESOURCE.findall(line):
                # Probes write to ../work. build_info.json is generated only for exports.
                if resource.startswith("../work/") or resource == "build_info.json":
                    continue
                if "godot/" + posixpath.normpath(resource) not in paths:
                    errors["res://"].append(f"{name}:{n} -> res://{resource}")

    links, errors["links"] = broken_links(root, docs)
    source = "\n".join(code)
    uids = set(UID.findall(source))
    candidates = [p.relative_to(root).as_posix() for p in assets if not referenced(p, source, uids)]
    print(f"Markdown {len(docs)}개 · 내부 링크 {links}개 · 검사 대상 자산 {len(assets)}개")
    for key, label in [(".uid", "고아 UID"), (".import", "고아 import"),
                       ("links", "깨진 문서 링크"), ("res://", "누락된 리소스")]:
        items = errors[key]
        print(f"[{'FAIL' if items else 'PASS'}] {label} {len(items)}개")
        for item in items:
            print("  " + item)
    print(f"[REVIEW] 미사용 자산 후보 {len(candidates)}개")
    for item in candidates:
        print("  " + item)
    return int(any(errors.values()))


if __name__ == "__main__":
    if os.name == "nt":
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    try:
        sys.exit(audit(ROOT))
    except (OSError, UnicodeError) as exc:
        print(f"[ERROR] 검사 실행 실패 · {exc}", file=sys.stderr)
        sys.exit(2)
