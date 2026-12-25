"""Manage launchd overrides for the local inference Mac."""
import fcntl
import json
import os
from pathlib import Path
import pwd
import re
import subprocess
import sys
import time

STATE = Path("/var/db/mac-llm-services")


def launchctl(*args):
    return subprocess.run(
        ["/bin/launchctl", *args], text=True, capture_output=True, check=False
    )


def disabled(domain):
    result = launchctl("print-disabled", domain)
    if result.returncode or "disabled services" not in result.stdout:
        raise RuntimeError(result.stderr.strip() or "cannot read launchd overrides")
    return set(re.findall(r'"([^"]+)"\s*=>\s*(?:disabled|true)\b', result.stdout))


def targets(groups, domain):
    key = "daemons" if domain == "system" else "agents"
    return {
        "com.apple." + label: group
        for group, entries in groups.items()
        for label in entries.get(key, [])
    }


def apply_overrides(domain, wanted, previous, state):
    owned = set(state.read_text().splitlines()) if state.exists() else set()

    def save():
        tmp = state.with_suffix(".tmp")
        tmp.write_text("".join(f"{s}\n" for s in sorted(owned)))
        tmp.replace(state)

    # Only reverse changes from this installation.
    for label in sorted(owned - wanted.keys()):
        result = launchctl("enable", f"{domain}/{label}")
        if result.returncode:
            print(f"{domain}/{label}: restore failed: {result.stderr.strip()}", file=sys.stderr)
        else:
            owned.remove(label)
            save()
    for label in sorted(wanted.keys() - previous):
        result = launchctl("disable", f"{domain}/{label}")
        if result.returncode:
            print(f"{domain}/{label}: refused: {result.stderr.strip()}", file=sys.stderr)
        else:
            owned.add(label)
            save()


def reconcile(domain, groups, mode):
    # GUI jobs use the user's persistent override database.
    live = domain.replace("user/", "gui/")
    wanted = targets(groups, domain)
    current = disabled(domain)
    if mode == "apply":
        apply_overrides(domain, wanted, current, STATE / domain.replace("/", "-"))
        current = disabled(domain)

    pending = []
    if launchctl("print", live).returncode:
        print(f"{live}: session unavailable, skipping running jobs", file=sys.stderr)
        return
    for label, group in wanted.items():
        job = f"{live}/{label}"
        if label not in current:
            print(f"{group}: {job} not disabled", file=sys.stderr)
        elif launchctl("print", job).returncode == 0:
            if mode == "status":
                print(f"{group}: {job} still loaded", file=sys.stderr)
            else:
                result = launchctl("bootout", job)
                pending.append((group, job, result.stderr.strip()))
    if pending:
        time.sleep(1)
    for group, job, reason in pending:
        if launchctl("print", job).returncode == 0:
            print(f"{group}: {job} still loaded {reason}".rstrip(), file=sys.stderr)
    print(f"{domain}: {len(current & wanted.keys())}/{len(wanted)} disabled")


def main(user, config, mode="status"):
    uid = pwd.getpwnam(user).pw_uid
    domains = ["system", f"user/{uid}"]
    groups = json.loads(Path(config).read_text())
    if mode == "login":
        domains = domains[1:]
    elif mode == "boot":
        domains = domains[:1]
    elif mode not in ("apply", "status"):
        raise SystemExit("Usage: mac-llm-services [status]")
    if mode in ("login", "boot"):
        # Wait for macOS to load jobs that sometimes ignore the overrides.
        time.sleep(20)
    if mode == "apply":
        if os.geteuid() != 0:
            raise SystemExit("Activation requires root")
        if not groups and not STATE.exists():
            return
        STATE.mkdir(mode=0o700, exist_ok=True)
    for domain in domains:
        try:
            if mode == "apply":
                with (STATE / "lock").open("a") as lock:
                    fcntl.flock(lock, fcntl.LOCK_EX)
                    reconcile(domain, groups, mode)
            else:
                reconcile(domain, groups, mode)
        except (RuntimeError, OSError) as exc:
            print(f"{domain}: {exc}", file=sys.stderr)


if __name__ == "__main__":
    main(*sys.argv[1:])
