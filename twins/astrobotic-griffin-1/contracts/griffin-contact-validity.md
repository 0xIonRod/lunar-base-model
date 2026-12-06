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

## Verification

Three cases are registered against GR-040 in `twin.toml`, all at the standard
eight physics substeps:

- `griffin_high_impact_validity`: a one-tick native force input accelerates every
  authored dynamic body together. The first contact closes far above the crash
  speed; one crash warning and one pause cover every dynamic body of the coupled
  lander, whose pose, flight controller, guidance and validity observer clocks
  stay fixed.
- `griffin_nominal_contact_validity`: powered descent confirms touchdown without
  a validity event or object pause, and the observer continues for another
  30 ticks. Flight descent speed exceeds the contact limit before touchdown,
  showing that the policy is not a flight-speed clamp.
- `griffin_engine_off_impact`: the production flight-input path disables guidance
  while throttle stays zero. The ballistic drop lands faster than the crash speed;
  one crash warning explains the coupled pause, and pose, flight controller,
  guidance and observer clocks stay stopped for another 30 ticks.

These cases do not qualify the complete surface mission, long-term landing
stability or impact absorption.
