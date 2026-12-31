#!/usr/bin/env python3
"""Finds the jobs of the CI of main that fail and pass on the same commit.

    flake_rate.py [--days 15] [--threshold 2] [--issue]

A job is flaky on a commit when it failed in one run or attempt of the CI on that commit, and passed in another:
the code did not change, only the result did. The nightly run often tests the commit of the last push, and a rerun
tests it again, so they give the second result. The rate of a job is the number of its flaky commits divided by the
number of commits it ran on, over the last days. The jobs above the threshold are listed; with --issue, the open
issue labeled flaky is updated, created, or closed when no job is left.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from collections import defaultdict
from datetime import datetime, timedelta, timezone

LABEL = "flaky"
TITLE = "Flaky jobs in the CI of main"
MARKER = "<!-- flake-rate -->"


def api(path: str) -> list[dict]:
    """The pages of the GitHub API at [path], merged."""
    output = subprocess.run(
        ["gh", "api", "--paginate", "--slurp", path], check=True, capture_output=True, text=True
    ).stdout
    return json.loads(output)


def runs_of_main(repository: str, days: int) -> list[dict]:
    """The completed runs of the CI on main of the last [days] days, every attempt included."""
    since = (datetime.now(timezone.utc) - timedelta(days=days)).strftime("%Y-%m-%d")
    pages = api(f"repos/{repository}/actions/workflows/ci.yml/runs?branch=main&status=completed&created=>={since}&per_page=100")
    return [run for page in pages for run in page["workflow_runs"] if run["event"] != "pull_request"]


def jobs_of(repository: str, run: dict) -> list[dict]:
    """The jobs of every attempt of [run]."""
    pages = api(f"repos/{repository}/actions/runs/{run['id']}/jobs?filter=all&per_page=100")
    return [job for page in pages for job in page["jobs"]]


def flaky_jobs(results: dict[str, dict[str, list[str]]], threshold: float) -> list[dict]:
    """The jobs whose share of commits with both a failure and a success is at least [threshold] percent.

    [results] maps each job name to the conclusions it had on each commit.
    """
    flaky: list[dict] = []
    for name, commits in results.items():
        mixed = [sha for sha, conclusions in commits.items() if "failure" in conclusions and "success" in conclusions]
        rate = 100 * len(mixed) / len(commits)
        if mixed and rate >= threshold:
            flaky.append({"job": name, "rate": rate, "flaky": len(mixed), "commits": len(commits), "shas": mixed})
    return sorted(flaky, key=lambda job: (-job["rate"], job["job"]))


def report(flaky: list[dict], repository: str, days: int, threshold: float) -> str:
    lines = [
        MARKER,
        f"Jobs of the CI of main that failed and passed on the same commit over the last {days} days, "
        f"at {threshold:g}% of their commits or more. Tag the test `flaky` and fix it, as CONTRIBUTING.md says.",
        "",
        "| Job | Rate | Commits | Example |",
        "| --- | --- | --- | --- |",
    ]
    for job in flaky:
        sha = job["shas"][0]
        lines.append(
            f"| {job['job']} | {job['rate']:.1f}% | {job['flaky']} of {job['commits']} "
            f"| [{sha[:8]}](https://github.com/{repository}/commit/{sha}) |"
        )
    return "\n".join(lines) + "\n"


def update_issue(repository: str, body: str | None) -> None:
    """Writes [body] in the open issue labeled flaky, or closes it when [body] is None."""
    found = subprocess.run(
        ["gh", "issue", "list", "-R", repository, "--label", LABEL, "--state", "open", "--search", f'"{TITLE}" in:title',
         "--json", "number", "--jq", ".[0].number // empty"],
        check=True, capture_output=True, text=True,
    ).stdout.strip()
    if body is None:
        if found:
            subprocess.run(["gh", "issue", "close", "-R", repository, found, "--comment", "No flaky job left."], check=True)
        return
    if found:
        subprocess.run(["gh", "issue", "edit", "-R", repository, found, "--body", body], check=True)
        return
    subprocess.run(["gh", "label", "create", LABEL, "-R", repository, "--force", "--color", "fbca04",
                    "--description", "A test or job that fails and passes on the same code"], check=True)
    subprocess.run(["gh", "issue", "create", "-R", repository, "--title", TITLE, "--label", LABEL, "--body", body], check=True)


def main(arguments: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--days", type=int, default=15)
    parser.add_argument("--threshold", type=float, default=2)
    parser.add_argument("--issue", action="store_true", help="update the issue labeled flaky")
    options = parser.parse_args(arguments)
    repository = os.environ["GITHUB_REPOSITORY"]

    results: dict[str, dict[str, list[str]]] = defaultdict(lambda: defaultdict(list))
    for run in runs_of_main(repository, options.days):
        for job in jobs_of(repository, run):
            if job["conclusion"] in ("success", "failure"):
                name = re.sub(r"\s+", " ", job["name"])
                results[name][run["head_sha"]].append(job["conclusion"])

    flaky = flaky_jobs(results, options.threshold)
    body = report(flaky, repository, options.days, options.threshold)
    print(body)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as file:
            file.write(body)
    if options.issue:
        update_issue(repository, body if flaky else None)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
