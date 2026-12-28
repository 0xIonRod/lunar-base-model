# Griffin verification boundary

## Sun-facing autonomous descent

The operator-requested GSA-011 study yaws the forward solar bank's +Z outward
normal toward the mounted probe's measured Sun azimuth. The IMU quaternion keeps
this heading reference separate from the thrust-vector tilt needed for landing.
The 60 m final approach begins Sun-aligned with all attached rigid bodies at rest;
guidance commands descent immediately. FLIP shares the initial yaw so its fixed
adapter starts without a rotational constraint error. `heading_ready` qualifies
azimuth error within 5 degrees and yaw rate within 0.02 rad/s for the observer;
heading qualification does not pause descent. The first accepted pilot flight
input releases the heading reference through the GNC authority gate, and native
contact handoff retires automatic attitude requests.

`GriffinSolarRequirements::GriffinDescentSunPointingStudy` owns the study limits:
initial heading qualification within 2 s, tracking for at least 3 s, and an
observer timeout of 180 s. These are simulation acceptance settings, not flight
GNC tolerances. Transit Sun pointing, thermal exceptions and full mission-window
coverage are open in `implementation_gaps.md`. Array electrical performance is
accepted by the bounded power/thermal study.

Run `GriffinSolarRequirements::Verify_GriffinDescentSunPointing` on
`tests/griffin_sun_pointing.usda`; its typed SysML constraint consumes sampled
acquisition time, tracking error, automatic authority and qualified landing
handoff. `GriffinFunctionalRequirements::Verify_GriffinGncHandoff` covers
selection, first-input release and reconnect, and
`GriffinSimulationAccuracyRequirements::Verify_GriffinLandingStability` the
post-touchdown stability interval. The simulator's
`scripts/api/test_attitude_heading.py --output <evidence-dir>` covers analytic
heading signs, antipodal recovery, tilt, rate readiness and manual authority.

## Landing stability screen

GR-036 screens the 60-second settling interval against the ten-degree study
attitude envelope, 0.05 m/s horizontal speed, 0.01 rad/s angular speed and one
0.35 m pad radius of horizontal displacement, with four-pad contact throughout.
The interval starts at touchdown. `vehicles/griffin_1.usda` declares it once the
lander has moved no faster than the same 0.05 m/s (`inputs:touchdown_ground_speed_mps`)
and stayed quiet for 0.5 s (`inputs:touchdown_dwell_s`): a lander that still slides
or rocks on its gear has not landed.
These are project screening choices, not supplier landing ratings or a no-slip
equilibrium qualification.

## Photovoltaic temperature and cooling

Solar cell temperature affects both available conversion power and the
reference-temperature rating. FLIP exposes `inputs:solar_cell_temperature_k`,
`outputs:solar_temperature_k`, `outputs:solar_temperature_factor` and
`outputs:solar_heat_w`; its prescribed setting is 298.15 K, not an estimated
lunar operating temperature. The input can instead receive a panel thermal
network's temperature, with absorbed radiation minus actual bus delivery as that
network's heat load. The configurable -0.0037/K coefficient is the
[PVWatts crystalline-silicon study default](https://samrepo.nlr.gov/help/pvwatts_system_design.html),
not FLIP supplier data; absorptivity 1 is an ideal opaque absorber, and the 270 W
rating applies at the 298.15 K reference temperature.

`LunCo.Thermal.LimitedCoolingSink` and
`lunco://components/thermal/limited_cooling_sink.usda` expose maximum heat
rejection in W, minimum reservoir temperature in K and conductance in W/K. Heat
removal saturates at capacity and stops below the reservoir temperature. It is an
ideal external cooling boundary; pump power, finite coolant storage and flight
hardware are separate models.

## Battery energy model

The shared Modelica battery uses a flat voltage plateau with a normalized
empty-reserve taper, so its complete internal energy is exactly the authored
`capacity * voltage_nom` Wh. Current, stored energy and heat close the terminal
power balance through empty, recharge and full-charge saturation. Surplus at full
charge is an explicit ideal shunt; this is not a calibrated FLIP BMS or OCV curve.
The [battery analysis](../requirements/flip-battery-energy-analysis.md) records the
source, model derivation and hardware limits. Battery-temperature qualification
is open.

## Operator handoff

Selecting the lander preserves automatic guidance. Its first accepted flight
input establishes manual authority; returning the input to neutral keeps that
authority until explicit release or reconnection. The GNC model's
`inputs:piloted` is wired to the lander authority output used by the
flight-command mux. HUD callbacks request guidance engagement through a typed
event; the mission's Simulation actor owns the applied Modelica write.

## FLIP drivetrain heat

The shared `GearRatio` model applies efficiency in both power directions, exports
dissipated heat and checks its torque rating. `HeatLoad` facets route gearbox,
bearing, brake and tire losses into FLIP's lumped thermal banks without adding a
second mechanical force; native wheel, brake and tire forces stay with their
mechanical owners. A passive contact network conducts into wheel and averaged
near-contact ground masses, and actual support opens each ground conductor while
airborne. The lumping and conductances are study assumptions. The route-follow
case checks all four gearbox, bearing, brake and tire heat paths and the
wheel/ground thermal response.

## Ownership and acceptance scope

The SysML requirement packages own normative identities, requirement text,
study limits, and formal `require` constraint memberships. Verification cases
own `verify` relationships inside their `objective` blocks. USD supplies the
realized assembly; Modelica supplies continuous equations; Rhai selects those
providers, samples observations, orchestrates runs, and formats evidence. The
shared Rust/Rhai evaluator executes the supported scalar constraint subset.

## Current executable slice

- Payload capacity and the bus and tank geometric checks use reusable SysML
  constraints linked to their owning requirements.
- The generic evaluator resolves requirement identity and accepts only a
  matching `require` membership. `assume` is preserved in source projection
  but cannot satisfy an acceptance check. Results preserve `pass`, `fail`,
  `inconclusive`, and `error` with source revision and constraint fingerprint.
- The authored requirement-check catalog and Planned/mission/process
  groupings are implementation metadata, not a runtime invocation trace.
  Current evidence consists of the structural and layout reports, per-part
  observations, provenance record, and explicit payload constraint
  boundary evaluations. Those checks do not cover all requirements listed by
  `Verify_GriffinRequirements`.
- Rhai still measures composed USD mesh topology, extents, face winding,
  material properties, child presence, and live physics/mission telemetry.
  These measurements are provider observations; their geometry extraction,
  frame conversion, temporal sampling, and collection reductions are not yet a
  generic Rust provider surface.
- The compact egress geometry is owned by its replaceable Twin component and
  `GriffinFlipEgressStudy`. FLIP remains a separately sourced and loaded component.

## Geometry migration status

The physical top deck uses eight hidden convex beam colliders following the
SysML octagonal profile, and the central rover platform has a separate
geometry-derived collider. Composed Editor readback passed profile, topology,
and source-deviation checks.

The separate octagonal tank-support perimeter remains
distinct from the outer deck collider.

GR-021 remains planned until center of mass and inertia are sourced and frame-checked
for every dynamic body.

## Remaining acceptance boundary

1. `QueryUsdPrims` supplies one-snapshot collision bounds and composed mesh
   point arrays. The standard mechanical relation and SysML/USD check helpers
   expose the reusable calculations; the Twin observer chooses feature
   paths and SysML supplies required dimensions and tolerances.
2. Add resolved SysML feature navigation, constraint invocation/bindings,
   collection/index/aggregate operations, and quantity/unit/frame validation.
3. Map dynamic-body mass, center of mass, inertia, collider ownership,
   contacts, and solver state to typed provider facts. Keep unavailable or
   stale samples inconclusive.
4. Model configuration and temporal applicability in source before treating
   a landing, detach, or FLIP egress run as acceptance evidence.
5. Capture a source revision, composed document generation, physics run
   configuration, observation time/frame, and evidence artifact identity in a
   single result package.

The full gap inventory and migration order are in
[`implementation_gaps.md`](implementation_gaps.md). A structural pass does not
qualify landing dynamics, structural loads, propulsion, or FLIP egress.
