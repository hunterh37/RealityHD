<!-- BUILD-POLICY:BEGIN -->
## BUILD POLICY (HARD, overrides any skill or earlier instruction)
Cause of 100% CPU and heat: many sessions each ran xcodebuild after every small edit; one build uses ~430% of 12 cores.
- Do NOT run xcodebuild, swift build or swift test for polish, UI, copy, spacing, color, animation or asset edits.
- Build only when: (1) the user asks, (2) a change set is complete and cannot be checked another way, (3) a public API or project.yml changed.
- Max one build per prompt. Never build after each edit, never build to "verify" a one-line change, never rebuild an unchanged tree.
- Do NOT capture screenshots or boot simulators for polish prompts unless the user asks. No visual loops by default.
- Check Swift edits by reading the code. Pure-logic packages: `swift test --filter <one test>` through buildq, not the full suite.
- Every build goes through `~/.claude/scripts/buildq -- <cmd>`. buildq runs 1 build machine-wide and adds `-jobs 4`.
- Skills that mandate a build or capture loop (vision-doper, vision-design, vision-visual-pass, compete-*) skip those steps unless the user asked for them in the prompt.
- Final reply states `build: skipped` when no build ran.
<!-- BUILD-POLICY:END -->

@AGENTS.md
