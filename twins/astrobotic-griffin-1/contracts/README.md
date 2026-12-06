# Griffin contract architecture

This folder is the reviewable design-contract layer for the Griffin Twin. It
does not contain USD source and it is not a second runtime loader. The
executable contract surface remains in `../tools/`, because the current Twin
runtime discovers `tools/*.rhai` at the top level only.

## Ownership

| Layer | Owner | Purpose |
|---|---|---|
| `contracts/*.md` | Twin authors | Explain part obligations, units, provenance, and acceptance policy. |
| `requirements/*.sysml` | Twin authors | Domain-split Griffin requirements, integration usages, component contracts, study limits, and verification cases. |
| `requirements/flip_*.sysml` | Twin authors | Separately owned FLIP rover and subsystem requirements; FLIP remains an independently loaded component. |
| `tools/griffin_spec.rhai` | Twin authors | Read-only typed projection of SysML values for authoring and verification. |
| `tools/griffin_requirements.rhai` | Twin authors | Stable Rhai API for lint, reports, live gates, and command limiters. |
| `tools/griffin_visual_builder.rhai` | Twin authors | Presentation geometry, component references, collision proxies, materials, and render exhaust bindings. |
| `tools/griffin_propulsion_builder.rhai` | Twin authors | Executable main/RCS feed topology, propellant mass properties, force-actuator installation, and guidance authority. |
| `tools/griffin_power_builder.rhai` | Twin authors | Electrical/thermal network assembly and source-owned Griffin/FLIP electrical ratings. |
| `tools/griffin_assembly_support.rhai` | Twin authors | Shared composed-document reads, authoring identities, and typed plan diagnostics. |
| `tools/griffin_surface_mission_report.rhai` | Twin authors | Bounded mission evidence and verdict construction from explicitly passed mission state. |
| `components/**/*.usda` | Twin authors | Reusable component assets with explicit presentation or physical roles; no flight CAD/B-rep. |
| composed USD | Editor / typed USD command bus | Own authored geometry, transforms, schemas, relationships, and metadata. |
| scenario test | Twin scenario | Mount the composed stage and emit the production verdict. |
| Rust runtime | generic simulator | Supplies query, typed edit, projection, and test seams; no Griffin-specific policy. |

Presentation plans consume propulsion identities and public output paths;
they do not own feed wiring, mass properties, or controller force ratings.
The vehicle USD composes those subsystem plans into one installed assembly.
Each builder returns a dry typed operation plan before applying it through
the shared journal boundary.

Do not duplicate a numeric requirement in a scene file and a script. A value
belongs in its domain or component SysML package; Rhai observers read that
source through the generic SysML query and evaluator. The Markdown records the
ownership boundary. A value that is not source-backed must
remain explicitly marked as a study proxy or `TBD`.

`../requirements/griffin_vehicle_assembly.sysml` defines the system-level part
composition, subsystem multiplicities, and cross-asset FLIP payload reference.
`GriffinVisualConfiguration` remains the owner of the assembly frame and
ordered instance stations. Identity arrays and count attributes sit beside the
graph, which does not provide automatic source-feature-to-USD or provider
bindings.

## Check execution

The same check functions are used in two contexts:

1. `griffin_requirements::lint((), root)` runs against the mounted Twin stage
   in a production scene test.
2. `griffin_requirements::runtime_report((), root)` is the runtime suite: it
   returns the current structural findings, audits every manifest-owned component,
   runs the relational layout report, and returns machine-readable results
   for the Twin scenario to combine with named constraint observations.
3. `griffin_requirements::lint_live(doc_id, root)` and the focused reports run
   against an already open headful Editor document.

Before the structural checks run, the production evaluator validates the
co-located SysML source and confirms the selected
`Griffin1Requirements::Verify_GriffinRequirements` case exists. Supported
source-defined scalar predicates execute through the generic constraint IR.
Rhai selects providers, reads composed observations, orchestrates checks, and
formats evidence; structural geometry predicates are evaluated in Rhai until
generic Rust USD providers exist for them.

Live authoring must use typed `ApplyUsdOps` plans through the Editor tools. A
check failure is evidence for the next edit; it is never repaired by hiding a
proxy, clamping a pose in Rust, or rewriting USDA on disk.

Run the runtime suite through the task's owned production session using
`RunRhai`/`RunScenario`, or through its mapped production scene-test gate.
Session identity, scene revision, and the resulting verdict belong to the run.
The authored check catalog and Planned/mission/process groupings are status
metadata, not execution receipts. A green result covers only the structural,
layout, part, provenance, and explicit payload boundary observations
emitted by that run; it does not imply that all requirements in the aggregate
verification objective passed.

The visual suite follows the same boundary. `griffin_flip_visual.rhai` reads
the componentized presentation stage, checks every named child, and compares
selected composed geometry bounds with SysML SI datums. A live Editor document
can be updated with `griffin_visual_builder::apply_visual_components(...)`; the
single `ApplyUsdOps` acknowledgement and subsequent generation query are the
authoring/evidence pair. The visual suite emits its complete structured result
set on the generic `<channel>_EVIDENCE` telemetry event before the stable
verdict line, so a frame and composed query can be paired by source revision.
The presentation assembly uses four compact tank pods (`TankPX`, `TankNX`,
`TankPZ`, `TankNZ`) to match the four-tank SysML study configuration; these
remain render-only and do not replace the dynamic tank bodies.

## Planned evolution

The check engine sits behind the stable public library name. Further suite modules may be added as additional flat `tools/*.rhai` libraries (for
example `griffin_checks_geometry.rhai`) and called by the facade. A recursive
tool directory would require a generic loader change in Rust and is not needed
for this Twin.

## Contracts

| Contract | Scope |
|---|---|
| [system-architecture.md](system-architecture.md) | Subsystem ownership, runtime interactions, model fidelity and release qualification |
| [parts.md](parts.md) | Part obligations and provenance |
| [checks.md](checks.md) | Active and planned requirement checks |
| [verification.md](verification.md) | Current verification boundary |
| [implementation_gaps.md](implementation_gaps.md) | Open model, standards and simulator gaps |
| [griffin-contact-validity.md](griffin-contact-validity.md) | GR-040 contact-model validity and crash handling |
| [griffin-compact-egress.md](griffin-compact-egress.md) | Compact egress tracks and manual release |
| [flip-controlled-egress.md](flip-controlled-egress.md) | Tethered FLIP descent study |
| [flip-motion-runtime.md](flip-motion-runtime.md) | FLIP motion, steering and wheel-force model |
| [flip-parameters.md](flip-parameters.md) | FLIP mission-model parameters |
| [griffin-power-thermal.md](griffin-power-thermal.md) | Solar power and cooling |
| [griffin-solar-geometry.md](griffin-solar-geometry.md) | Solar array geometry |
| [griffin-solar-collision.md](griffin-solar-collision.md) | Solar panel stock colliders |
| [griffin-engine-skirt.md](griffin-engine-skirt.md) | Engine skirt geometry |
| [griffin-june-bus.md](griffin-june-bus.md) | Bus appearance from the June integration photograph |
| [griffin-performance.md](griffin-performance.md) | Interactive performance target |
| [griffin-verification-context.md](griffin-verification-context.md) | Shared environment of the powered component fixtures |
| [science-imaging-payloads.md](science-imaging-payloads.md) | METAL and LandCam-X instruments |
| [authoring.md](authoring.md), [declarative-assembly.md](declarative-assembly.md) | Typed authoring procedure and declarative assembly proposal |
