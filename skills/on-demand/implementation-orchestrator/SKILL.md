---
name: implementation-orchestrator
description: Workflow skill on top of coordinator. Implements one approved plan with several steps through step branches, per-step review and fixes, independent verification, and one commit per step. Use when asked to execute an existing plan with subagents, standalone or in a supervisor's branch. Not for planning, review-only requests, or unrelated assignments.
disable-model-invocation: true
---

# Implementation orchestrator

A workflow on top of the [coordinator](../coordinator/SKILL.md) skill. Read that skill first, if you have not: its delegation, verification, reporting, supervisor, and safety rules apply here. This skill adds the loop for building one approved plan with several steps. Where the two differ, this skill wins for the build.

Continue through the plan without routine approval requests. Implementation choices are yours; requirements and safety boundaries are fixed.

If the plan requires live checks or writes to external systems, read [references/live-checks.md](references/live-checks.md) before the first one.

## Start from the actual state

Read the approved plan. If no approved plan exists, ask for it rather than inventing scope. Run the relevant tests to record a baseline, so new failures can be told apart from existing ones.

Identify the acceptance criteria, project checks, progress record, and the **feature branch** that collects the work. In a supervisor's branch, that is the branch named in your brief. Commits are how work moves between workers, reviewers, and you, so confirm commit authorization before the first worker starts.

Work in **steps**: the plan's own steps or tickets, each worth one review, with its acceptance criteria and the steps it depends on. Merge trivial plan items into one step. Build nothing for later steps, and record useful out-of-scope findings instead of implementing them.

## Testing contract

Beyond loading the `tdd` skill, read its testing and mocking references. Use the seams approved in the plan or project guidance; if they are missing or must change, get approval before test work starts. Give workers and reviewers the approved seams.

Implementation reports name the protected behavior, the seam, and the red and green commands with their results. A passing suite alone does not show that a new test catches its regression; when a test's value is in doubt, have the worker break the behavior in a disposable copy and show the test go red.

## Per-step loop

A step is **ready** when every step it depends on is integrated. Run ready steps in parallel, each worker in its own worktree on its own step branch. Without worktree support, run steps one at a time.

1. **Implement.** Create the step branch from the feature branch tip and record that tip as the step's **base**. Start a worker that follows the `implement` skill as a delegated worker and commits on the step branch. In Pi, pass `skill: "implement"` and confirm the launch reports no missing-skill warning; otherwise give the skill's absolute path in the brief. Project checks must pass before it reports.
2. **Strip comments.** Run the [no-comments](../no-comments/SKILL.md) skill on `<base>..<step head>`, with its Comment Sicko subagent in the step's worktree. Hand its accepted fixes to the step's worker, which commits them on the step branch with the comment deletions and reruns the project checks. Treat its constraint-encoding offers as unattended: encode only what the plan or a recorded approval covers, and log the rest as open. Review starts from the new head.
3. **Review.** Run the `code-review` skill on the commit range `<base>..<step head>`, against the plan and the step's acceptance criteria; supply both so it does not stop to ask. Its Standards and Spec reviewers run as two parallel read-only subagents with fresh contexts. Reviewers report the commit, the violated requirement, and the evidence; they do not edit.
4. **Fix.** Act only on findings that survive code-review's verify step. Log Human callouts covered by recorded approvals in the decision log; escalate the rest. Resume the implementer, or start a fresh one with the same brief, to add fix commits on the step branch, including removal of confirmed unnecessary complexity. If the fixes change behavior, review the fix range `<previous head>..<new head>` again. The worker that applies fixes never reviews its own changes.
5. **Verify independently.** Read the step's full diff, run the project checks, and exercise the actual behavior: acceptance criteria, relevant failure paths, regressions. Tie evidence to the exact commit verified.
6. **Integrate**, one step at a time. If the feature branch moved past the step's base, have the step's worker merge the feature branch tip into the step branch and resolve conflicts, then rerun the checks and re-verify what the merge touched. Squash the step onto the feature branch as one conventional commit containing only its changes, and inspect the staged diff. Never commit the progress record or the plan. Do not push.
7. **Report and continue.** Update the progress record, add a decision-log row with the step's result and evidence, send one line on what now works and how it was verified, and start any newly ready steps without waiting for acknowledgment.

Return failures to the appropriate worker and repeat the relevant part of the loop. Never weaken checks to obtain a pass; record any baseline exception explicitly.

## Workers

Besides the coordinator's brief contents, give each worker its worktree, step branch and base, and a report limit. Point to the plan and progress record instead of copying them.

Workers commit only on their step branch. They never push, integrate into the feature branch, or change the plan, project instructions, progress record, decision log, or environment configuration. Put these limits in every brief.

If a worker fails, inspect its state and commits before resuming or replacing it, and pass on what has already been ruled out. In Pi, keep the feature's runs in one mission.

## Progress record and decision log

Keep two files. The progress record holds the current state, and the decision log holds the history.

- **Progress record:** use the project's designated one, else the Pi mission record, else `PROGRESS.md`. Keep a file-based record out of git: ignore it, never force-add it, and ask before untracking one that is already tracked. Keep it short and current: step status, step branch and base, and the decision log's path. Replace stale lines.
- **Decision log:** follow the [show-me-your-work](../show-me-your-work/SKILL.md) skill. Add a row for each step result, fix round, revert, blocker, and decision with its reason and evidence. Never copy rows into the progress record.

After compaction or restart, read the record, then check live workers, worktrees, and step branches before continuing. Saved context alone does not prove a worker is still running.

## Finish

After the last step, exercise the complete user workflow and rerun the project checks on the feature branch. Passing steps do not prove they work together.

Run the decision log's audit and its review by another vendor's model. Then report with the coordinator's report, adding a short walkthrough of the complete workflow, the decision log's path, and its Attention section. Remove the worktrees and step branches you created once their steps are integrated. A step is complete only after its verification and its integration commit.
