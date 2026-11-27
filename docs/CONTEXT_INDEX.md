# Context index

Current milestones are the V3 native store migration and Audio Quality Overhaul V2 P0 for Rain Observatory. The active audio bundle uses preexisting, rights-verified recordings. Read [next actions](NEXT_ACTIONS.md) and [benchmark status](AUDIO_BENCHMARK_REPORT.md).

| Need | Location |
|---|---|
| Scope, instruction priority | [Master](../SONVELLA_MASTER_PROMPT.md), [Audio V2](../SONVELLA_MASTER_PROMPT_2.md), [efficiency protocol](../TOKEN_OPTIMIZATION.md), [agent instructions](../AGENTS.md) |
| Find a requirement | [Product index](PRODUCT_SPEC.md), [line matrix](REQUIREMENT_TRACEABILITY.md), `tools/project/workstreams.json` |
| Plan and progress | [Plan](MASTER_PLAN.md), [backlog](TASK_BACKLOG.md), [status](IMPLEMENTATION_STATUS.md), [decisions](DECISION_LOG.md) |
| Research cache | [Competitors](COMPETITOR_RESEARCH.md), [architecture](ARCHITECTURE.md), [platforms](PLATFORM_SUPPORT.md), [billing](SUBSCRIPTION_ARCHITECTURE.md), [license policy](LICENSE_POLICY.md) |
| Real app | `lib/`, `lib/rituals/`, `assets/l10n/`, `pubspec.lock` |
| Content and rights | [Catalog](CONTENT_CATALOG.md), [source archive](SOURCE_ARCHIVE.md), [production](AUDIO_PRODUCTION.md), `assets/registry/`, `content/`, `tools/audio/` |
| Native store content delivery | [Master V3](../SONVELLA_MASTER_PROMPT_3.md), [store architecture](CONTENT_DELIVERY_ARCHITECTURE.md), [store setup](STORE_CONTENT_SETUP.md), [console state](STORE_CONSOLE_STATE.md), [V3 trace](CONTENT_DELIVERY_TRACEABILITY.md) |
| Evidence and blockers | [Test report](TEST_REPORT.md), [performance](PERFORMANCE_REPORT.md), [limitations](KNOWN_LIMITATIONS.md), `docs/evidence/` |
| Current data handling | [Development privacy notes](PRIVACY.md), `lib/session.dart`, `lib/rituals/` |

Flutter UI and one local layered audio engine. Offline starter, no ads, accounts, cloud runtime or paid generation. Keep local QA builds distinct from publisher-approved content. Highest priorities are actual audio lifecycle validation, reachable workflows, content review and repeatable build gates. Native mobile devices, signing/store access and human listening reviews remain release dependencies.
