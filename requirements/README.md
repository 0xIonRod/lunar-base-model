# Vehicle requirements

This folder is the canonical creation record for the two vehicles in the
Griffin-1 workstream. Research files hold source notes; these records turn the
useful, verified facts, explicit project assumptions, and open questions into
build requirements.

## Records

- [FLIP Rover](flip-rover.md) — rover body, mobility, power, solar articulation,
  payload interface, and visual/engineering boundaries.
- [Griffin Lander](griffin-lander.md) — lander structure, egress tracks, payload
  adapter, deployment sequence, and flight-data boundaries.

The executable Twin adds an explicit ownership record for every reusable
subassembly. `twins/astrobotic-griffin-1/twin.toml` lists these as
`[[components]]`; each entry points to one component SysML file and one unique
qualified verification case. That case owns the component's `.usda` fixture
and Rhai observer. A component may share the assembled vehicle scene at
runtime, but it must not share another component's requirement source,
fixture, or script.

## Maintenance rule

Before changing CAD, USD, Modelica, Rhai, or scenario behavior, read this index
and the applicable vehicle record. When a new source, visual reference, design
decision, or tested result changes creation work, update the record in the same
change. Each entry should preserve:

- a stable requirement ID;
- fact, project requirement, study proxy, or `TBD` status;
- units and the date learned or changed;
- source/evidence and the implementation impact.

Do not turn an unknown into a precise value without evidence. When a proxy is
needed, label it as a proxy and record what will replace it.

## Articulation rule

Any moving mounted part requires a separate rigid body plus an explicit named
joint. Record the parent body, child body, joint type, axis, limits, stowed and
deployed poses, actuator/lock behavior, and an acceptance check. A hierarchy or
visual parent alone is not a physical attachment. This applies to the FLIP
solar panel and to future articulated parts.

## Current implementation anchors

- CAD sources: [freecad/README.md](../freecad/README.md)
- FLIP USD asset: `twins/astrobotic-griffin-1/vehicles/flip.usda`
- Griffin USD asset: `twins/astrobotic-griffin-1/vehicles/griffin_1.usda`
- Griffin surface sequence: `twins/astrobotic-griffin-1/scenes/griffin_1_surface_ops.usda`
- Source records: `research/flip_rover.md` and
  `twins/astrobotic-griffin-1/research/griffin_1_assumptions.md`
