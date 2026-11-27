# SONVELLA — TOKEN-EFFICIENT AUTONOMOUS DEVELOPMENT PROTOCOL

## 1. PRIMARY OPTIMIZATION OBJECTIVE

From this point forward, apply the following optimization priorities throughout the entire Sonvella project:

1. Product quality and correctness.
2. Complete implementation of the Master Prompt.
3. Long-term maintainability and reliability.
4. Token and model quota efficiency.
5. Execution speed.

Execution time is NOT a concern.

I am willing to wait longer if doing so reduces unnecessary token consumption and model quota usage.

Prefer computationally expensive but token-efficient approaches whenever practical.

Do not sacrifice product quality, visual polish, audio quality, feature completeness, testing coverage, security, accessibility, or maintainability to save tokens.

Optimize unnecessary reasoning, context consumption, repeated analysis, and verbose communication—not the product itself.

This protocol supplements the original Master Prompt. It does not replace or reduce its requirements.

## 2. MINIMIZE CONVERSATIONAL OUTPUT

Avoid unnecessary conversational text.

Do not:

- Repeatedly explain your implementation plan.
- Narrate every action.
- Describe routine terminal commands before executing them.
- Provide lengthy progress updates.
- Repeat requirements already documented.
- Explain obvious implementation decisions.
- Output entire source files into the conversation.
- Repeat code that has already been written to disk.
- Produce lengthy summaries after minor changes.
- Generate motivational or congratulatory messages.
- Ask for confirmation on ordinary development decisions.

Write code directly into project files.

Execute commands directly.

Store detailed technical information in repository documentation rather than duplicating it in conversation.

Only communicate when:

- A meaningful milestone is completed.
- A critical blocker requires human intervention.
- A significant architectural decision needs attention.
- A security or licensing concern is discovered.
- Required credentials or permissions are unavailable.
- The current execution session must end.

Keep milestone reports concise and factual.

## 3. CONTEXT WINDOW MANAGEMENT

Treat the filesystem as persistent project memory.

Do not rely on conversation history as the primary source of project state.

Read the complete Master Prompt during initial project initialization.

Afterward, use a compact requirement index and traceability matrix to locate relevant sections.

Do not repeatedly load the entire Master Prompt into active context unless necessary for a comprehensive audit or resolving conflicting requirements.

Maintain a compact project context file:

`docs/CONTEXT_INDEX.md`

This file should contain:

- Current project phase.
- Current milestone.
- Essential architectural decisions.
- Non-negotiable constraints.
- Relevant source file locations.
- Relevant documentation locations.
- Active blockers.
- Current implementation priorities.
- References to detailed requirements.

Keep this index concise.

Do not duplicate entire documents inside the context index.

When starting a task, load only the files, documentation sections, interfaces, and requirements directly relevant to that task.

Use targeted searches instead of broad repository dumps.

## 4. INTELLIGENT FILE READING

Before reading large files, determine which sections are actually needed.

Prefer:

- ripgrep
- Targeted file searches
- Symbol searches
- Language server references
- AST-based analysis
- Line-range extraction
- Git diff
- Git history
- Dependency graphs
- Structured metadata queries
- Targeted log extraction

Avoid:

- Reading entire large files when only one function is relevant.
- Repeatedly reading unchanged files.
- Dumping entire directories into context.
- Loading generated files unnecessarily.
- Reading binary files as text.
- Loading complete dependency source trees.
- Reading complete lockfiles without a specific reason.
- Loading massive JSON manifests when filtered results are sufficient.

Exclude irrelevant generated directories from routine searches, including:

- Build outputs
- Dependency caches
- Temporary files
- Generated artifacts
- Production audio masters
- Large image assets
- Model weights
- Tool caches

Read full files when necessary to understand architectural relationships, prevent regressions, or perform comprehensive reviews.

Do not optimize file reading so aggressively that correctness suffers.

## 5. PREFER COMPUTATION OVER LLM REASONING

Whenever a task can be reliably completed using deterministic code, scripts, or existing tools, prefer those methods.

Execution time is inexpensive compared with unnecessary model token consumption.

Use Python, Dart, shell scripts, PowerShell, FFmpeg, and other appropriate tools for:

- Batch file processing.
- Asset conversion.
- Audio normalization.
- Audio analysis.
- Loudness measurement.
- Spectral analysis.
- Silence detection.
- Duplicate detection.
- File hashing.
- Metadata extraction.
- Manifest generation.
- License validation.
- Audio loop validation.
- Image resizing.
- Image compression.
- Asset inventory.
- Localization consistency checks.
- Dependency analysis.
- Test execution.
- Screenshot generation.
- Performance measurement.
- Structured report generation.

Do not manually reason through thousands of repetitive data entries when a script can process them.

Do not generate hundreds of repetitive records individually when a validated generator can produce them.

Use the model primarily for tasks requiring judgment, creativity, architecture, problem-solving, and quality assessment.

## 6. BATCH PROCESSING

Group similar operations into efficient batches.

For example:

- Process an entire audio collection using one reusable pipeline.
- Validate all asset licenses using one registry validator.
- Generate related metadata using structured templates.
- Resize and compress artwork in batches.
- Render multiple MIDI compositions through a shared production toolchain.
- Run related tests together.
- Generate localization resources through reusable scripts.
- Generate screenshots through automated test scenarios.

Avoid unnecessary model interactions between individual batch items.

Use checkpoints and resumable processing for long-running operations.

If a batch contains failures, return only:

- Failed item identifiers.
- Relevant error messages.
- Failure categories.
- Required corrective actions.

Do not return thousands of successful records to the model context.

## 7. TERMINAL AND TOOL OUTPUT OPTIMIZATION

Keep terminal output concise without hiding important errors.

For verbose commands:

- Save complete output to log files.
- Display compact summaries.
- Display exit codes.
- Display relevant warnings.
- Display failing tests.
- Display actionable errors.
- Read additional log sections only when needed.

Avoid repeatedly displaying:

- Entire successful build logs.
- Entire dependency installation logs.
- Thousands of passing test cases.
- Large generated manifests.
- Complete audio analysis reports.
- Full directory listings.
- Repetitive compiler messages.
- Large JSON responses.

For long-running operations, use appropriate timeouts and progress checkpoints.

Do not continuously poll processes at unnecessarily short intervals.

Allow computational tasks to run to completion when practical.

Never suppress critical warnings, security findings, licensing problems, or unexpected failures merely to reduce output.

## 8. REUSABLE AUTOMATION

Before performing a repetitive operation manually, determine whether it will occur again.

If so, create a reusable script or tool.

Build reusable automation for:

- Audio production.
- Music composition and rendering.
- MIDI generation.
- Audio mastering.
- Asset validation.
- License validation.
- Artwork processing.
- Content pack generation.
- Localization.
- Screenshot generation.
- Visual regression testing.
- Audio regression testing.
- Performance benchmarking.
- Release validation.

Prefer improving an existing tool over repeatedly generating new one-off implementations.

Make automation deterministic where practical.

Support:

- Configuration files.
- Reusable templates.
- Seeded generation.
- Incremental processing.
- Checkpoints.
- Caching.
- Resume capability.
- Structured error reporting.

Do not regenerate unchanged outputs.

## 9. AUDIO AND MUSIC PRODUCTION EFFICIENCY

Sonvella requires hundreds of high-quality audio assets and original musical compositions.

Do not use expensive LLM reasoning separately for every routine asset-processing step.

Create reusable production profiles for each genre and sound category.

Each profile may define:

- Musical scales.
- Chord progression rules.
- Instrument combinations.
- Arrangement structures.
- Tempo ranges.
- Melody constraints.
- Rhythmic patterns.
- Dynamic behavior.
- Sound design parameters.
- Mastering parameters.
- Quality thresholds.
- Metadata templates.

Use these profiles to generate diverse content through scripts, local AI models, procedural systems, MIDI composition, and rendering pipelines.

Use the model to design, review, and improve the production profiles rather than manually controlling every note of every composition.

However:

- Do not produce hundreds of nearly identical tracks.
- Do not substitute random notes for meaningful music.
- Do not reduce musical quality to save tokens.
- Do not skip subjective listening review requirements.
- Do not fabricate licensing verification.

Use automated analysis to identify problematic assets.

Reserve deeper model analysis and human review for:

- Representative tracks.
- New musical genres.
- Failed quality checks.
- Unusual compositions.
- High-risk licensing cases.
- Flagship music collections.

Cache AI-generated assets and intermediate production outputs.

Do not regenerate approved music or sound assets unless a specific quality problem requires it.

## 10. VISUAL ASSET AND UI/UX EFFICIENCY

Maintain the highest visual quality specified in the Master Prompt.

Token optimization must not result in generic UI, reduced animation quality, repetitive layouts, or low-quality artwork.

Create reusable systems for:

- Design tokens.
- Typography.
- Color palettes.
- Motion curves.
- Animation primitives.
- Gesture handling.
- Haptic feedback.
- Artwork processing.
- Environmental shaders.
- Particle effects.
- Parallax layers.
- Responsive layouts.
- Accessibility.

Reuse technical foundations without making every screen visually identical.

Generate original artwork in coherent collections.

Use reusable generation profiles for visual consistency.

Cache approved artwork.

Use automated image processing for resizing, cropping, compression, and thumbnail generation.

Do not repeatedly send identical screenshots or images into model context.

Use targeted visual inspection:

- Inspect flagship screens carefully.
- Inspect representative device sizes.
- Inspect changed components.
- Inspect visual regression failures.
- Inspect complex animations and gestures.
- Perform comprehensive visual audits at major milestones.

Use automated screenshot comparison where appropriate.

Do not replace actual visual inspection with automated checks alone.

## 11. RESEARCH EFFICIENCY

Perform thorough research when required, but avoid repeated research.

Maintain a persistent research cache containing:

- Source URLs.
- Research dates.
- Relevant findings.
- Official documentation references.
- Technical decisions.
- Licensing conclusions.
- Unresolved questions.

Before conducting new research, check whether the question has already been answered.

Reuse verified findings when still applicable.

Prefer official documentation and authoritative sources.

Extract relevant sections instead of loading entire websites or documents.

Avoid repeatedly researching the same competitors, packages, APIs, or technologies.

Revalidate information when:

- It may have changed.
- A dependency version changes.
- A platform requirement changes.
- A license changes.
- Previous evidence is insufficient.
- A release-critical decision requires current information.

Never fabricate research findings or assume cached licensing information remains valid indefinitely.

## 12. MULTI-AGENT TOKEN EFFICIENCY

Use multiple agents only when they provide meaningful benefits.

Execution speed is not a priority.

Do not launch multiple agents merely to finish faster.

Prefer sequential execution when parallel agents would duplicate context, research, planning, or code analysis.

When using subagents:

- Assign narrow, clearly defined responsibilities.
- Provide only relevant context.
- Reference specific files and requirement identifiers.
- Define expected outputs.
- Avoid sending the complete Master Prompt to every agent.
- Avoid overlapping assignments.
- Avoid repeated repository-wide analysis.
- Avoid unnecessary agent-to-agent conversations.
- Require concise result summaries.
- Require agents to write detailed findings directly to files.

The primary agent should coordinate architecture and integration.

Use specialized agents when their expertise materially improves quality or reduces total reasoning cost.

Do not create redundant review agents for routine changes.

Use independent review for critical architecture, security, audio engineering, subscription logic, licensing, and release-critical functionality.

## 13. ADAPTIVE REASONING EFFORT

Use the minimum sufficient reasoning effort for each task.

If the execution environment supports selecting different models or reasoning levels, use them appropriately.

### Low effort

Suitable for:

- File organization.
- Formatting.
- Routine metadata.
- Simple documentation updates.
- Mechanical transformations.
- Straightforward localization tasks.

### Medium effort

Suitable for:

- Standard feature implementation.
- Reusable script development.
- Routine tests.
- Batch asset processing.
- Well-defined UI components.
- Straightforward bug fixes.

### High effort

Suitable for:

- Complex feature implementation.
- UI/UX architecture.
- Animation systems.
- Gesture interactions.
- State management.
- Cross-platform integration.
- Complex debugging.
- Performance optimization.

### Extra High effort

Reserve for:

- Fundamental architecture.
- Real-time audio engine design.
- DSP engineering.
- Spatial audio.
- Generative music architecture.
- Difficult concurrency problems.
- Native audio integration.
- Complex subscription security.
- Critical licensing decisions.
- Severe performance problems.
- Comprehensive release audits.

Do not spend maximum reasoning effort on mechanical tasks.

If model or effort selection cannot be controlled programmatically, continue using the available configuration while applying all other token-efficiency strategies.

## 14. INCREMENTAL DEVELOPMENT

Prefer focused, incremental changes.

Before modifying existing code:

- Inspect relevant interfaces.
- Inspect affected dependencies.
- Inspect existing tests.
- Identify the smallest correct implementation scope.

Avoid unnecessary full-file rewrites.

Avoid rewriting working systems without a demonstrated architectural or quality benefit.

Reuse existing implementations when appropriate.

Do not repeatedly refactor the same code without measurable improvement.

Use Git diff and targeted reviews to understand changes.

Run focused tests during ordinary development.

Run broader regression suites at integration milestones.

Run comprehensive validation before release.

Do not skip necessary tests to save tokens.

## 15. ERROR HANDLING AND DEBUGGING

When an error occurs:

1. Capture the relevant error.
2. Identify the affected subsystem.
3. Inspect the smallest relevant code and log sections.
4. Form a testable hypothesis.
5. Apply a targeted correction.
6. Verify the result.

Avoid repeatedly attempting the same failed approach.

Do not regenerate entire implementations because of a small error.

Do not conduct repository-wide analysis for isolated failures unless evidence indicates a broader problem.

Use debuggers, profilers, diagnostic scripts, and automated reproduction tests whenever practical.

If a problem remains unresolved, increase reasoning depth rather than repeatedly making low-quality speculative changes.

Document persistent blockers to avoid repeating unsuccessful investigations in future sessions.

## 16. CACHE AND INCREMENTAL BUILD STRATEGY

Reuse existing results wherever safe.

Maintain caches for:

- Downloaded dependencies.
- AI model weights.
- Generated audio.
- Rendered MIDI.
- Audio analysis results.
- Processed artwork.
- Asset metadata.
- License evidence.
- Content pack outputs.
- Test artifacts.
- Research findings.

Use content hashes and dependency tracking to determine when regeneration is required.

Do not:

- Re-download unchanged dependencies.
- Re-render approved music.
- Re-process unchanged audio.
- Re-generate unchanged artwork.
- Rebuild all content packs after an unrelated code change.
- Re-run expensive generation tasks without a reason.

Invalidate caches correctly when source inputs, production parameters, or relevant dependencies change.

Prefer local storage and computation over repeated model interactions.

## 17. DOCUMENTATION EFFICIENCY

Documentation must remain useful, accurate, and concise.

Avoid maintaining multiple documents containing identical information.

Use a single authoritative location for each category of information.

Other documents should reference that location.

Prefer structured tables, requirement identifiers, concise decision records, and machine-readable status files.

Do not rewrite entire documentation files after minor changes.

Update only affected sections.

Maintain detailed documentation where necessary for:

- Architecture.
- Audio engineering.
- Music production.
- Asset licensing.
- Design systems.
- Subscription logic.
- Platform limitations.
- Release requirements.

Use compact status updates for routine development.

## 18. SESSION CONTINUITY AND CONTEXT COMPACTION

Before context compaction or session termination, save a concise checkpoint containing:

- Current phase.
- Current task.
- Completed work.
- Modified files.
- Relevant decisions.
- Test results.
- Known failures.
- Active blockers.
- Exact next actions.
- References to relevant documentation.

Store this checkpoint in:

`docs/NEXT_ACTIONS.md`

When resuming:

- Read AGENTS.md.
- Read the context index.
- Read the latest checkpoint.
- Inspect relevant repository changes.
- Load only task-specific requirements.
- Continue from the previous stopping point.

Do not restart planning.

Do not repeat completed research.

Do not recreate existing architecture.

Do not re-read every project document unless necessary.

Preserve access to the complete original Master Prompt for comprehensive audits.

## 19. QUALITY PROTECTION

The following are explicitly prohibited as token-saving strategies:

- Removing agreed features.
- Reducing content targets without approval or documented feasibility constraints.
- Shipping placeholder assets.
- Using generic UI instead of original design.
- Reducing animation quality.
- Removing gestures or micro-interactions.
- Generating low-quality music.
- Skipping licensing checks.
- Skipping important tests.
- Ignoring accessibility.
- Ignoring platform compatibility.
- Ignoring audio quality.
- Ignoring performance problems.
- Fabricating test results.
- Fabricating implementation status.
- Claiming unsupported functionality.
- Prematurely declaring the product complete.

If a task genuinely requires substantial reasoning, use substantial reasoning.

If a task genuinely requires extensive visual inspection, perform extensive visual inspection.

If a task genuinely requires multiple implementation attempts, perform them.

The goal is to eliminate waste, not necessary work.

## 20. COMPACT PROGRESS REPORTING

When a progress report is necessary, use the following format:

Phase: [current phase]

Completed:

- [meaningful result]
- [meaningful result]

Validation:

- [actual test or build result]

Blockers:

- [only genuine blockers, or None]

Next:

- [next actionable task]

Keep routine milestone reports under approximately 150 words unless additional information is necessary.

Do not repeat the complete project roadmap.

Do not include source code unless explicitly requested.

## 21. FINAL EXECUTION DIRECTIVE

Persist the essential rules of this protocol in AGENTS.md and reference this document from the project context index.

Apply these rules throughout all future Sonvella development sessions.

Use more computation, more local processing, more automation, more caching, and longer execution time when doing so reduces unnecessary model token consumption.

Use fewer repetitive explanations, fewer redundant file reads, fewer duplicated research tasks, fewer unnecessary agents, and fewer repeated analyses.

Maintain the complete product scope and highest achievable production quality.

Do not stop to explain how you will apply this protocol.

Apply it immediately and continue developing Sonvella autonomously.

**Optimize tokens, not time. Never compromise product quality.**
