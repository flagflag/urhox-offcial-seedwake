"""Install project reference dependencies after a cloud or local kit installation."""

from pathlib import Path
import subprocess
import sys


def ensure_cache_ignored(project):
    """Normalize cache ignores, preserving symlinks and all unrelated bytes and line endings."""
    path = project / ".gitignore"
    if path.is_symlink():
        return
    original = path.read_bytes() if path.exists() else b""
    bom = b"\xef\xbb\xbf" if original.startswith(b"\xef\xbb\xbf") else b""
    retained = []
    for line in original[len(bom) :].splitlines(keepends=True):
        rule = line.strip().removeprefix(b"!").removeprefix(b"/")
        if rule == b".cache" or rule.startswith(b".cache/"):
            continue
        retained.append(line)
    content = b"".join(retained)
    newline = b"\r\n" if b"\r\n" in original else b"\n"
    separator = b"" if not content or content.endswith(b"\n") else newline
    updated = bom + content + separator + b"/.cache/" + newline
    if updated != original:
        path.write_bytes(updated)


def main():
    """Prepare Git ignores and install required dependencies using the running interpreter."""
    project = Path(__file__).absolute().parent.parent
    from horizon import BUILDER, source_file
    installer = source_file(BUILDER.with_name("package_installer.py"))
    try:
        ensure_cache_ignored(project)
        subprocess.run(
            [
                sys.executable,
                "-B",
                str(installer),
                "--project",
                str(project),
            ],
            check=True,
        )
    except (OSError, subprocess.CalledProcessError) as exc:
        print(
            f"[install-post-process] Dependency installation failed; retained installed packages: {exc}",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
