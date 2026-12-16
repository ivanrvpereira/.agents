---
name: arena
description: "Run the same task on several models in parallel, pick the best attempt as the base, and graft the strongest parts of the others into it. Use for /arena, 'arena this', or when one attempt at a non-trivial artifact would lock in the wrong shape."
disable-model-invocation: true
---

# Arena

Several models attempt the same task. You grade them against a rubric, pick a base, and fold in the best parts of the others. Run the candidates and the judge as Pi subagents in one async workflow. Read the installed `pi-subagents` skill for the syntax.

## 1. Frame

Every candidate gets the same prompt, so the prompt is the contract.

1. State the artifact each candidate produces: a code change, a design sketch, or a document.
2. Write a rubric of 3 to 6 concrete criteria you can grade on this task. Only you and the judge see it. Candidates see only the task.
3. Pick 2 to 4 runners, one per vendor, from `enabledModels` in `~/.pi/agent/settings.json`, with high thinking (for example `anthropic/claude-opus-5-5:high`). Use the `delegate` agent with a `model` override. Repeat one model only when the work needs volume more than judgment. If a model fails to launch, drop it, keep at least two runners, and say so.
4. Write the shared grounding once to `.scratch/arena/<slug>/brief.md`: the task, the relevant files, the constraints, and what you already know.
5. Give each candidate its own output: a worktree for code (`worktree: true`), or `.scratch/arena/<slug>/candidate-<n>.md` for a document.

## 2. Fan out

Launch all candidates at once. Each brief gives the task, the grounding path, and the candidate's output location, and says: "Produce the artifact and a short rationale that names the alternatives you considered and why you rejected them. Do not read other candidates' outputs." If a candidate produces nothing, continue with the rest and note the dropout.

## 3. Cross-judge

When all candidates finish, run one read-only judge on a model from a different vendor than yours. It gets the rubric and the candidates labeled A, B, C, without model names. It scores each candidate on each criterion and recommends a base. If no other vendor is available, skip the judge and say so.

## 4. Pick a base

Read every candidate end to end, then score each one criterion by criterion, not on overall feel. Compare your scores with the judge's. Agreement confirms the pick. Disagreement means one of you is biased or the rubric is ambiguous, so read both rationales before you decide.

Pick the base a future maintainer can extend most easily without breaking invariants. On a tie, prefer the cleaner boundary or the smaller API.

## 5. Graft

Read each losing candidate once more for what is worth porting, usually one or two things each. Fold each graft into the base by hand so the result keeps one coherent design. Never paste mechanically.

If the candidates converge on one shape, ship that shape with no graft. If they diverge wildly, the frame was too loose: rewrite the prompt and run again instead of averaging.

## 6. Verify

Verify the merged artifact like any other work: run the tests and exercise the real behavior for code, and grade a design or document against the rubric. If verification finds a problem the arena missed, either the frame was wrong (reframe and run again) or a candidate caught it and you missed the graft (go back to step 5).

## Report

Give the merged artifact and a short note: the base and why, the judge's verdict or why you skipped it, each graft and its source, what you rejected and why, any convergence or dropouts, and the verification result. Remove the losing worktrees unless the user wants to inspect them.
