# Griffin contact-model validity

`vehicles/griffin_1.usda` owns the contact observer and its explicit 5 m/s study
limit. Native hull and four-leg `contact_approach_speed` outputs feed
`models/GriffinContactValidity.mo`, which composes the shared
`LunCo.Sensors.ContactSpeedEnvelope`. The limit applies at contact; ordinary
flight may exceed it. It is a conservative presentation-study cutoff, not a
calibrated material damage or absorption rating. Ramp-only and detached-payload
contacts are outside this observer's scope.

The existing lander `Subsystems` supervisor loads
`scenarios/griffin_impact_policy.rhai`. It imports the shared lander supervisor
for flight handoff and propellant reactions, and handles the retained validity
event through `PauseSimulationObject`. The warning includes measured approach
speed, the study limit and the producer tick. Native motion, constraints,
connected continuous models and object-owned scripts stop together. The external
mission observer and the rest of the scene remain usable. Restarting the scene
is the supported recovery boundary; resetting one backend is insufficient.

An impact faster than the scene's crash speed is a structural crash, judged by
the engine before the solver. The Griffin scenes keep the engine default of
10 m/s (`lunco:physics:crashSpeed` on the PhysicsScene). The engine arrests the
jointed assembly at the surface, emits one `physics.crash` warning with the
closing speed, the crash speed and the dissipated energy, and pauses the coupled
object under the `structural-crash` condition. The pause names the leg, hull or
wheel that struck first. It covers the same connected vehicle as the validity
pause, which therefore governs only landings between 5 and 10 m/s. Automatic
FLIP egress treats either pause as holding the lander and leaves the rest of the
scene running.

Production qualification used standard eight physics substeps. The nominal case
was qualified on 2026-10-24 with the regular development build, Tracy enabled and
one scene-test thread. The two crash cases were qualified on 2026-12-04 with a
release build:

- `griffin_high_impact_validity`: seven checks pass. A one-tick native force input
  accelerates every authored dynamic body together. FLIP's front-left wheel
  strikes first, closing at 299.5 m/s; the crash dissipates 233.32 MJ across the
  15 jointed bodies. One crash warning and one pause cover all 17 dynamic bodies
  of the coupled lander, whose pose, flight controller, guidance and validity
  observer clocks remain fixed.
- `griffin_nominal_contact_validity`: five checks pass. Production powered
  descent confirms touchdown at tick 1339, without a validity event or object
  pause; the observer continues for another 30 ticks. Peak flight descent is
  6.586 m/s, demonstrating that this policy is not a flight-speed clamp.
- `griffin_engine_off_impact`: seven checks pass. The production flight-input
  path disables guidance while throttle remains zero. The ballistic drop
  reaches 13.8 m/s; the NZ leg strikes first at 14.0 m/s, which is a crash that
  dissipates 474 kJ. One crash warning explains the coupled pause. Pose, flight
  controller, guidance and observer clocks remain stopped for another 30 ticks.

All three cases are registered against GR-040 in `twin.toml`. The 2026-10-24 receipts, logs and
authoring plans remain untracked under the application worktree's
`.cache/codex-evidence/performance-20261023/instability-latest/`. Application
commits `c82cd0072`, `5e5dc8c9a`, `248b5a230` and `731716005` provide initial
velocity admission, coupled warnings, native port ownership and unambiguous
supervisor activation respectively. These gates do not qualify the complete
surface mission, long-term landing stability or impact absorption.

The mounted `ValidateSysml` source-set check and active Twin verification
registry report no errors. GR-040 has its typed source-evidence link and formal
response predicate; the source set retains 153 unrelated acceptance warnings.

A separate graphical observation through simulation tick 5422 (90.367 s)
retains the same identities and sessions for all 12 continuous participants;
their clocks never move backwards, and authored source hashes and modification
times remain unchanged. This covers nominal descent and post-touchdown operation.
It does not reproduce or close the reported interactive mid-flight reload.
