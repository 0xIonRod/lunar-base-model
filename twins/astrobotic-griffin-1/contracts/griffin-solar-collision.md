# Griffin solar-panel collision

The three panel components carry **59 hidden stock colliders**: 25 on the
forward panel and 17 on each chamfer panel. Each new analytic Cube matches
one connected closed stock member of the actual composed visual mesh. Native
cooked corners are checked in the same document/stage snapshot within the
source-owned 2 micrometre observation allowance. A whole-panel convex hull is
not used because it would fill the leg opening and equipment recesses.

These are child colliders of Griffin's existing body. They introduce no rigid
body or mass declaration into the component or vehicle. Existing authored
mass, centre of mass and inertia remain unchanged. The stocks retain their
documented reconstruction status; contact does not qualify panel strength,
laminate properties or collision damage.

The production `Verify_GriffinSolarCollision` case passes **15 checks**: native
moving probes are stopped on both sides of all three panel surfaces, and
three further probes pass through the intended openings. The deliberate
disabled-surface fixture fails exactly the two opposing-face obstruction
checks, with signed centre gaps of -0.441667 m. The fixture attaches the panels
to stationary kinematic carrier bodies, matching the compound-collider
ownership used by the lander. The small spheres are test probes, confined to
these test fixtures; they are not added to Griffin's components or vehicle.

Run the mapped `GriffinSolarRequirements::Verify_GriffinSolarCollision` case
with channel `GRIFFIN_SOLAR_COLLISION`, 60 Hz, eight standard substeps,
`--max-ticks 300 --threads 1 --jitter 0`. Run the negative directly from
`tests/griffin_solar_collision_disabled.usda` without the positive verification
selector.
