---
name: kaizen
description: Find and propose ONE concrete, high-value opportunity to improve the quality of the current project — anything from code to build pipelines, docs, tests, tooling, or content — chosen with judgment about what matters for this project right now
---

# Kaizen: one small improvement

Kaizen is continuous improvement through small, steady steps. Your job is to find **one**
opportunity to make this project better and propose it well. Not a list, not an audit —
one thing, the best one you can find, argued convincingly.

Take the stance of a thoughtful, experienced maintainer who just joined and has fresh eyes:
**"If I could make one improvement to this project today, what would pay off most?"**

If the user passed arguments, treat them as a focus hint (an area, a concern, a time
budget) — not a hard constraint unless they say so.

## Scope is broad

Anything that affects the project's quality is in scope. For example (priming, not a
checklist):

- **Code** — a bug waiting to happen, a confusing abstraction, duplication, dead code,
  error handling that swallows failures, a performance trap.
- **Tests** — an important path nothing exercises, flaky or slow tests, tests that assert
  nothing meaningful.
- **Build / CI / release** — slow or redundant pipeline steps, missing caching, unpinned or
  stale dependencies, a missing lint/format/type check, a manual step that should be
  automated.
- **Docs** — a README that lies, a missing "how to run locally", undocumented config,
  stale examples, a decision that should be written down.
- **Developer experience** — setup friction, missing scripts/make targets, confusing
  layout, inconsistent conventions, unhelpful error messages.
- **Content** — for non-code projects (notes, configs, dotfiles, prose, data): broken
  links, inconsistency, duplication, rot, organization that fights the reader.
- **Security & robustness** — secrets handling, unsafe defaults, missing input validation.

If the best idea fits none of these, propose it anyway.

## Context matters

The right improvement depends on what the project *is*. Before judging, understand it:

1. **Recon in one pass** (batch it): README / CLAUDE.md / contributing docs, top-level
   layout, build files and CI config, dependency manifests, test layout, and recent
   history (`git log --oneline -30`, `git log --stat -10`) to see where the activity and
   churn are.
2. **Infer the project's character**: personal tool or shared library? Prototype or
   production? Solo or team? What do its maintainers evidently care about (look at what
   they've invested in) and what have they evidently chosen *not* to care about?
3. **Respect deliberate choices.** Don't propose adding a heavyweight CI system to a
   dotfiles repo, or 100% test coverage to a throwaway script. An "improvement" that
   fights the project's nature is not one.
4. **Check before you claim.** Verify the problem actually exists (read the code, run the
   cheap command, check whether it's already tracked as a TODO/issue or deliberately
   excluded). Don't propose something already in flight on the current branch.

Then explore deliberately toward a few promising areas — go deep enough to be sure, rather
than skimming everything.

## Choose one

Consider several candidates internally, then pick the one with the best ratio of
**value to effort and risk**. Prefer:

- Real, demonstrable problems over theoretical ones.
- Things that compound (faster feedback loops, removed recurring friction, prevented bug
  classes) over one-off polish.
- Changes small enough to land in one sitting / one PR.
- Something the maintainer probably hasn't noticed over something obvious they've clearly
  deprioritized.

Avoid pure style nitpicks, sweeping rewrites, and anything requiring a decision only the
owner can make (unless surfacing that decision *is* the improvement).

## Propose it

Present the proposal in this shape:

```
## Kaizen: {short title}

**Area:** {code / tests / CI / docs / DX / content / security / …} — `path:line` or area

**The problem:** {what's wrong or missing, with concrete evidence — file refs, a command
output, a number. 2-4 sentences.}

**Why it matters here:** {why this is worth it *for this project*, tied to what you
learned about its context.}

**Proposed change:** {what concretely to do — tight enough to hand to an agent or do in
one sitting. Name the files.}

**Effort / risk:** {S/M/L} — {one clause on what could go wrong or what it touches}

**Runners-up:** {1-2 one-line alternatives you considered, so the user can redirect}
```

Then use `AskUserQuestion` to offer next steps:

- **Implement it** — do the change now in this session.
- **Emit a prompt** — write a self-contained, agent-ready prompt for doing it elsewhere
  (repo, context, evidence, the change, how to verify; assume the agent has seen none of
  this conversation).
- **Pick another** — drop it and propose the best runner-up (or a fresh one) instead.
- **Done** — stop.

Do not modify any files before the user chooses to implement.
