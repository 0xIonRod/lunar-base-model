# Astrobotic Griffin-1 / Moon Base II Twin

This Twin is a LunCoSim study model for the planned Astrobotic Griffin-1
mission, now presented by NASA as Moon Base II. It composes a generic LunCoSim
powered-descent lander and a four-wheel FLIP dynamics/visual study proxy, a
source-backed
LROC NOBILE03 South-Pole DEM, live Modelica co-simulation, USD-authored
connections, and a Rhai mission sequence.

It is an integration and operations study, not a flight-validated Griffin
vehicle model. Public Griffin and FLIP engineering data must replace the
surrogate vehicle values before any performance, landing, structural, or
mobility claim is made. The terrain source is real LROC data, but the selected
regional center is a reproducible study anchor, not a confirmed touchdown
coordinate.

The USD engine assemblies require LunCoSim commit `21eeefa75` or a revision
containing it, including the shared
`components/propulsion/pressure_fed_engine.usda` asset and matching
`PressureFedValve` health input. The updated authoring and diagram guidance is
published on LunCoSim's `tutorials` branch. Use the complete matching asset set;
a binary-only rebuild with older shared assets is insufficient.
See [the saved system diagrams](views/README.md) for full-scene, feed and internal
engine views.
The [system architecture](contracts/system-architecture.md) defines current subsystem
ownership, runtime interactions, model fidelity and release qualification.

The current plume interface requires the coordinated single-volume propulsion
update in LunCoSim: `plume.wesl`, `plume_field.wesl`, `blackbody_radiance.wesl`,
the shared engine visual/helper, and the matching Modelica outputs. Deploy that
asset set with this Twin. Each nozzle has one `Flame`; broad/core emission uses
`core_fraction`, `core_width` and separate colour pairs in one bounded ray.
`steps` is the total ray ceiling and `Shader.inputs:seed` is authored per emitter. The removed
`FlameCore` volume and `core_envelope_radius_m` output are no longer part of the
interface. See the [update and validation boundary](contracts/plume-render-update-2026-11-12.md).
An older library reports unresolved `NozzleDesign.gamma_out` or
`NozzleDesign.exit_lip_angle_rad`; rebuilding Rust alone cannot supply missing
Modelica assets. Main and RCS plumes share the Modelica gas/energy model and
shader field, with optical study assumptions in `GriffinPlumeStudy`.

The current FLIP drive also requires the shared `LunCo.Electrical.DCMotor`
`coast_at_zero` parameter. Deploy the matching Modelica asset with the Twin;
FLIP selects open-circuit idle, while other vehicles retain the default drive.
See the [ramp shading and release receipt](contracts/griffin-ramp-release-2026-10-28.md).

Autonomous landing requires the shared `Lander.mo` contact-cutoff repair:
pad-contact engine cutoff has its own bounded angular-rate limit, while final
four-pad settled handoff retains its stricter limit. The production landing
passes two fresh 60-second stability trials. See the
[landing repair and validation](contracts/landing-cutoff-2026-11-12.md).

The [30 October texture pass](contracts/texture-refinement-2026-10-30.md) refines
the bus/deck metal, tank and skirt blankets, FLIP brushing and solar electrodes.
It adds no lights or emission. Material identities, appearance assumptions and
unknown grades remain documented in the [material register](research/materials.md).
The four finish sources declare `lunco.shadow-receiver.surface.v1`: their
shared PBR calls use the rasterized surface position, matching view depth and
bounded normal. This allows LunCoSim's conservative directional-shadow scissor
without changing appearance, filtering or shadow texel density. Shader source
reload retires that optimization proof for the loaded Shader asset's lifetime;
use a fresh simulator process for performance acceptance after shader editing.


The production scene includes the rail-mounted METAL imager on FLIP and the
LandCam-X camera on Griffin. Select `METALContextCamera` to see the ground
alongside the rover or `LandCamXContextCamera` to look down and outward from
the lander. Both provide ordinary rendered views. The [instrument review](contracts/science-imaging-payloads.md)
shows the installed hardware and records the optical and mounting assumptions.

## Current FLIP rover — 2026-10-26

**14 November validated controlled egress:** DEPLOY FLIP requests landing qualification,
balanced tether preload, adapter release, restrained descent, four-wheel ground
transfer and unloading. When the HUD reports both lines unloaded, click
**DISCONNECT TETHERS** to release them and enable manual drive. The button is
disabled while attached, loaded or unstable. The
production scene and headless verification use the same controller. The egress controller and landed route read their qualified study and CAD values from the mounted Twin’s prepared SysML source set. Modelica
models two routed, tension-only rear-wheel bridles with a reduced balanced-sling
resultant, bounded powered payout/take-up, finite electrical demand and lumped
heat rejection. Native wheel wrench ports carry the
loads and the lander receives the opposite reaction. End rigging, geometry,
fabric properties, actuator limits and the sequence are study assumptions, not released Astrolab flight
requirements. The [safe-egress review](contracts/griffin-safe-egress-2026-11-13.md)
records references, implementation boundaries and [runtime evidence](contracts/griffin-safe-egress-2026-11-13.md#validation).
The mapped deployment gate checks seven egress requirements plus the two
source-bound landing datums, including restrained descent, line release and manual drive. Live ribbons follow the Modelica routing
and rear-wheel bridles; the disconnect command removes their view. The visual
adapter reads the six Modelica routing coordinates for each visual refresh.
The scenario prepares the authored anchor and guide points in local coordinates
at startup. The solver and ribbon view share their projection through the live
lander, ramp and wheel poses. While waiting for deployment, it reuses the two
published ribbons when all four poses, all six routing coordinates and both
applied curve revisions match. Clearing a ribbon or moving the mechanism
causes the view to publish again. In the landed tracking view, run the
`scenarios/tests/griffin_parked_tether_views.rhai` scenario with the active scene’s `doc_id` before release to
check stationary ribbons, restoration after a clear and updates on deployment.
The tether controller validates its full set of 42 outputs whenever it consumes
the physical state. Both readers reject missing or non-finite samples. Use Standard
rendering for lighting inspection: Fast deliberately renders standard materials
unlit. Tank-support frames have shared coplanar face coverage removed.
See the [compact-egress contract](contracts/griffin-compact-egress-2026-10-28.md)
for geometry, sources, checks and the remaining dynamics boundary.
A subsequent [upper-hardware visual pass](contracts/griffin-upper-visuals-2026-10-29.md)
adds the two prominent horizontal pressurant bottles, deck infill and mounting
heads, and a finer skirt blanket finish. The four main tank assemblies remain
intact; placement of the third confirmed helium tank remains unresolved.
The [exterior-blanket follow-up](contracts/griffin-exterior-blankets-2026-10-29.md)
fills eight bus frame bays with silver blanket panels. The controlled egress
sequence above supersedes its earlier deferred-tether status.
The operational scene retains its original Sun lighting. The earlier
[Sun-only correction and release-overload reproduction](contracts/griffin-sun-only-2026-10-28.md)
records the superseded free-release configuration.

The surface-operations and visual scenes now use `vehicles/flip_v5.usda`, with
the retained CAD meshes, four native wheel hinges, physical suspension sliders
and moving solar-panel mechanism. Finite battery power, solar generation,
drivetrain/tire thermal networks, route control and the vessel HUD are connected.
The original `vehicles/flip.usda` remains the source of the shared thermal
subassembly and the older proxy requirement fixtures.

Mounted viewport cameras can be selected from the Camera menu. Griffin's
`LandingContextCamera` looks down and forward over the landing terrain, while
`DeckEgressCamera` frames FLIP and the compact egress side. FLIP's
`ForwardDriveCamera` shows the terrain ahead; `RearEgressCamera` looks back
toward Griffin during departure; FLIP's `WheelContactCamera` shows the front
wheel and nearby terrain while driving. For landing and release close-ups,
Griffin also has an `UnderbellyOperationsCamera` and a dedicated camera for
each footpad: `LegPXCamera`, `LegNXCamera`, `LegPZCamera`, and `LegNZCamera`.
These four cameras are fixed to the main body sidewall and look outward/down
at their corresponding leg. Their root paths are `/Griffin1/Leg*Camera`; they
do not move with the leg spring bodies. The f/8 exposure supports inspection of
shadowed hardware. See [mount/framing validation](contracts/body-leg-cameras-2026-11-12.md).
`PayloadReleaseCamera` watches the FLIP adapter. The existing mast views remain
available. These added poses are visual study estimates, not claimed
flight-camera mount or boresight coordinates. Griffin's landing views follow
the documented roles of its terrain-relative navigation camera and
hazard-detection lidar, alongside ESA's LandCam-X landing camera; public
sources do not define the viewport transforms used here ([NASA](https://www.nasa.gov/stmd-flight-opportunities/transitions-of-flight-tested-technologies/hazard-detection-lidar-system-goes-to-the-moon/), [ESA](https://www.esa.int/Science_Exploration/Human_and_Robotic_Exploration/LandCam-X_a_lunar_landing_camera)).

The surface-operations scene opens on the operator's `Avatar` camera, which
follows the lander from powered-descent start. `GriffinTrackingCamera` is a
virtual pan/tilt observer from the reusable `components/cameras/` library. It sits on
the sun-facing side of the site for a lit three-quarter view of Griffin. Its
Modelica controller reads Griffin's live world-position ports through explicit USD
connections and drives two revolute joints with rate-limited commands. The
camera and joint rig have no rendered body or mast. The `.mo` controller is
authored in this Twin and uses the simulator's compiled Modelica artifact
cache. The camera remains available in the Camera menu alongside the freeflight
avatar and vehicle-mounted views.

The operations scene uses the regional lunar terrain as Griffin's landing
surface, without a decorative deck or perimeter lights. The terrain remains
the contact authority, and `LandingTarget` remains the guidance reference.

Open `scenes/flip_cad_drive.usda` for interactive driving without an automatic
test taking control. Its avatar starts at `(8, 5, 10)` in the terrain frame,
aimed at the rover. See the [CAD acceptance receipt](contracts/flip-cad-runtime-2026-10-26.md)
for motion, braking, panel/EPS, reload and avatar movement checks.

While FLIP is mounted on Griffin, the payload adapter prevents independent
driving. The compact tracks are fixed: there is no long-ramp unfolding action.
Use F / DETACH ROVER for manual adapter release. Tether restraint is not simulated.
Standalone driving remains available in `scenes/flip_cad_drive.usda` using W/S,
A/D and Space. Older folding-ramp fixtures retain their historical controls.

The FLIP solar-panel card provides **OPEN SOLAR PANEL** and **STOW SOLAR PANEL**
in View. Both use the existing Modelica deployment controller and native hinge;
they remain available while FLIP is mounted on Griffin and after detachment.
The full surface-operations mission starts the mounted panel stowed. Opening
commands the authored 82-degree deployment target; stowing commands zero.
**O** opens the panel; **S** stows it while FLIP is unpossessed, including
while mounted. When driving FLIP, S keeps its normal reverse function; use
the Stow button then.
The [mission and panel test receipt](contracts/flip-panel-mission-2026-10-27.md)
records the earlier landing failure and hinge tracking error, plus the tested
mount correction and shortcuts. Full mission acceptance after the mount
correction is still open.

The Griffin deck datum is 2.119999885559082 m. The CAD payload root is 0.70 m
above it; its adapter anchor is `(0, -0.7, 0)`. The mission retains the
172.483-degree lander heading. Mounted FLIP is yawed 90 degrees relative to it
(82.483 degrees) so its -Z forward points along the port egress rails; the
payload joint has the matching attachment rotation. Full landing, release and ramp traversal
remain a separate mission acceptance gate; subsystem passes do not qualify it.

## Griffin model correctness

The [27 October visual realism pass](contracts/griffin-visual-realism-2026-10-27.md)
uses the June integration photograph to guide silver-gray insulation, separate
metal finishes, domed landing-pad covers, service bundles, clamps and avionics
connectors. The public photographs guide appearance; detail dimensions and
material settings remain study assumptions. Contact bodies, mass, propulsion
and guidance are unchanged. This pass does not close the recorded landing failure.

See [the 2026-10-21 Griffin audit](contracts/griffin-model-audit-2026-10-21.md)
for the reference comparison, production checks and remaining fidelity gaps.
The [earlier 22 October checkpoint](contracts/griffin-model-audit-2026-10-22.md)
records the original 35-case registry cohort (31 passes), subsequent focused
checks, and the physics, ramp-appearance and performance findings at that revision.
The current native ramp drive-control interface is available in
[LunCoSim USD commit d389c12f1](https://github.com/LunCoSim/lunco-sim/commit/d389c12f1).
The [ramp visual analysis](contracts/griffin-ramp-visual-analysis-2026-10-22.md)
records the original outward-stow mismatch against the supplied reference.
The later [integrated packaging correction](contracts/griffin-integrated-packaging-review.md)
widens the bus to an estimated 4.50 m, reconstructs a compact FLIP, folds the
ramps 30° inward from vertical and aligns the legs with the solar openings.
Its screenshot and native static-clearance receipts document this bounded
visual checkpoint; loaded deployment, flight dynamics and 60 FPS real-time
acceptance remain open.
The [interface and internal battery review](contracts/griffin-interface-validation-2026-10-22.md)
records the subsequent correction of the protruding battery case, explicit
visual collision roles, and clean mounted USD preflight. It preserves the
wider bus, inward ramps and leg/panel alignment from the packaging checkpoint.
The [FLIP chassis finish review](contracts/griffin-chassis-finish-2026-10-22.md)
adds source-owned pale and silver PBR finishes, a 42-check component gate,
and a bounded rendering diagnostic. Wheel and panel fidelity remain open.
That review also records the integrated optimization IMU repair: the original
267-check acceleration gate passes at its unchanged norm limit. Loaded landing,
ramp deployment and clean full-mission performance remain open.
The [folded-ramp inspection](contracts/griffin-ramp-interference-2026-10-22.md)
confirms that the saved middle tracks intersect their fixed transitions.
Its unequal-length, opposite-toe-sweep candidate is a design study awaiting
complete clearance/runtime verification. The first [detached root section](contracts/griffin-ramp-root-section-2026-10-23.md)
is now authored and component-tested at 2.149084054 m. It is not mounted in
the vehicle; the installed mechanism still has the recorded interference. The
[shorter middle and connected hinge fittings](contracts/griffin-ramp-middle-section-2026-10-23.md)
now pass their separate component gates. The [toe and revised lower fold](contracts/griffin-ramp-toe-section-2026-10-23.md)
also pass their component gates. The saved [two-bank packaging fixture](contracts/griffin-ramp-packaging-study-2026-10-23.md)
assembles all three unequal sections and visible fixed bridges. The
[raised root interface](contracts/griffin-raised-root-interface-2026-10-23.md)
now passes 22,176 payload/bridge observations through the full sampled path,
including between-sample motion allowance. The nominal walking seam measures
2 mm; minimum certified payload separation is 50.1168 mm. The revised root
passes 128 production checks. Open `tests/griffin_ramp_packaging.usda` for
this saved static review.
The later [root bearing checkpoint](contracts/griffin-root-bearing-2026-10-23.md)
installs four bored inboard housings and connected stems, with 776 conservative
root mating comparisons and a passing standalone housing gate.
The [fixed-structure sweep](contracts/griffin-ramp-fixed-structures-2026-10-23.md)
extends the path study to 480 measured fixed-pose targets across 11,088
observations, with explicit between-sample allowance and obstruction rejection.
The dish, feed arm and moving-to-moving interfaces remain outside that result.
The production vehicle still contains the earlier mechanism. Full obstacle
clearance, native loaded deployment and clean 60 FPS remain open.
The detached [airless wheel component](contracts/flip-airless-wheel-2026-10-23.md)
now reconstructs Venturi's cable/spring wheel architecture and passes 62
production checks. Its four installed render roots now pass 129 authored
wheel checks, with mechanical fields and wiring preserved. Native roll,
windowed appearance and the enlarged ramp payload study remain unaccepted;
the [installation checkpoint](contracts/flip-wheel-install-2026-10-23.md)
records an Editor projection defect separately.
The seven-engine/four-leg configuration is source-backed; current metric
dimensions, mass properties and propulsion ratings remain reconstruction or
integration-study inputs.

The four tank stations now determine the propellant-group centroids and live
diagonal inertia. Deploy shared Modelica commit `8a1604463` or newer with this
Twin: `LunCo.Propulsion.PropellantStatus` includes the mass-normalized tank-group
inertia parameters. The initial study COM is (0, 0.695, 0) m; dry mass and the
equal-fill reactant pairing remain explicit estimates.

The three Griffin arrays now supply a shared battery and avionics bus, with
individual panel thermal masses, capacity-limited coolers and signed sky/ground
radiative exchange. Collecting area
comes from the rendered cell fields; physical sunlight and panel temperature
feed electrical conversion. See the [solar power and cooling contract](contracts/griffin-power-thermal.md)
for the selected reference-cell data and explicit study assumptions. Simulator
commit `7f957dd2b` or newer supplies signed radiative exchange and the headless
held-input experiment API used by GEP-005. Deploy
shared controller commit `668ab5d0d` or newer: the solved avionics supply gates
flight commands. The GEP-004 vehicle gate observes battery depletion, command
suppression and physical main-engine/RCS shutdown under sustained demand.
Gold MLI and engine shields describe appearance and packaging;
their geometry does not establish thermal protection performance.

The [interactive performance contract](contracts/griffin-performance.md)
records the user-selected 60 FPS / 1280 × 720 / High-quality target with
real-time physics. This target remains open; component conformance is separate
from mission and performance acceptance. The [skirt contract](contracts/griffin-engine-skirt.md)
records the 22 October thickness-verification repair and its positive and
deliberately malformed production cases.

The [powered verification context](contracts/griffin-verification-context.md)
records the shared environment required by standalone component fixtures and
their current passing gates. GEP-005 qualifies one hour of the generated
electrical/thermal subsystem under held physical Sun inputs, with all panels
inside the reference-cell coefficient range. The power contract records the
surrogate emissivity and prescribed external thermal environments; this does
not qualify a one-hour flight/terrain replay or measured flight temperatures.

## Current public mission baseline

Reviewed on 25 November 2026.

- Voyager targets January 2027 for Griffin-1. Its landing system combines
  terrain-relative navigation, lidar hazard detection and avoidance, and
  navigation Doppler lidar. LandCam-X is a separate imaging payload.
  [Voyager, 24 November](https://voyagertechnologies.com/insights/testing-like-we-fly/) · [ESA, 12 October](https://www.esa.int/articles/about-us/directorates/human-and-robotic-exploration/moon/lunar-science-tech-demos/landcam-x)
- Griffin completed its environmental campaign at JPL in late September and
  returned to Pittsburgh for final assembly. The striped mass simulator visible
  atop the lander in the test photographs stood in for FLIP.
  [NASA/JPL photo set](https://science.nasa.gov/photojournal/voyager-technologies-griffin-1-completes-environmental-testing-at-nasa-jpl/)
- Voyager describes the target as near Mons Mouton. The Twin uses its existing
  NOBILE03 regional terrain and JD 2461395.5 TDB as a reproducible study site
  and epoch. The public site-selection account gives no precise touchdown
  coordinates or time. [Voyager site selection](https://voyagertechnologies.com/insights/how-voyager-chose-griffins-lunar-landing-site/)
- Astrobotic's Griffin-1 solar post records three arrays, transit Sun-pointing,
  and a surface Sun path contained in one mission quadrant. The June 2026
  integration image shows upright panels across adjacent lander faces in one
  sector. The Twin composes three referenced panel assemblies on the forward,
  beveled forward-starboard, and beveled forward-port faces. Their study stations, widths,
  support geometry, and surface appearance do not replace released installation
  dimensions, deployment limits, or electrical performance data.
- Astrobotic's June 2026 update says the integrated lander is moving through
  environmental testing, with FLIP to be integrated at the Florida launch
  processing site.
- Astrolab's public announcement describes FLIP as a FLEX Lunar Innovation
  Platform, with a public mass of nearly half a metric ton and a 30 kg payload
  capacity. These public values are not silently copied into the generic
  vehicle asset; the Twin records where the real values still need to enter.
- LROC's official NAC DTM NOBILE03 product is a 4 m/pixel polar-stereographic
  digital terrain model covering the Nobile South-Pole region. The source
  product, label, checksums, crop, and reprojection are recorded in
  `Assets.toml`, `docs/terrain-assets.md`, and the research record.

Sources:

- NASA, [Moon Base II: Astrobotic Griffin-1](https://www.nasa.gov/event/clps-flight-astrobotics-griffin-mission-one/)
- NASA, [NASA Provides Updates on Moon Base Cargo Landers and Tech Demonstrations](https://www.nasa.gov/missions/moon-base/nasa-provides-updates-on-moon-base-cargo-landers-tech-demonstrations/)
- NASA, [NASA Provides Update on Moon Base Rovers, Landers, Missions](https://www.nasa.gov/news-release/nasa-provides-update-on-moon-base-rovers-landers-missions/)
- Astrobotic, [Moon Manifest: Nobile Region 2026](https://www.astrobotic.com/lunar-delivery/manifest/)
- Astrobotic, [Griffin-1 Lunar Lander Unveiled Ahead of Environmental Testing](https://www.astrobotic.com/griffin-1-lunar-lander-unveiled-ahead-of-environmental-testing/)
- Astrobotic, [Griffin-1 integration photo, June 15, 2026](https://www.astrobotic.com/wp-content/uploads/2026/06/26.06.15_Griffin-1_PressConference_1348_Edit-scaled.jpg)
- Astrobotic, [Griffin's Solar Setup for Space and Moon Missions](https://lnkd.in/p/dJHz9duN) ([canonical LinkedIn activity](https://www.linkedin.com/posts/astrobotic_two-solar-panels-integrated-to-griffin-just-activity-7450595533745975296-qBEA))
- Astrobotic, [Griffin lander current product page](https://www.astrobotic.com/lunar-delivery/landers/griffin-lander/)
- Astrolab/Astrobotic, [FLIP rover joins Griffin-1](https://www.astrobotic.com/astrolabs-flip-rover-joins-astrobotics-griffin-1-to-the-moon/)

## Package layout

| Path | Purpose |
|---|---|
| twin.toml | Twin identity and default scene |
| twin.toml `[[components]]` | Explicit component ownership: one SysML requirement source and one unique Rhai verification binding per lander/rover subassembly |
| Assets.toml | Reproducible LROC NOBILE03 download manifest and checksums |
| scenes/griffin_1_surface_ops.usda | Mission composition and USD topology |
| scenes/griffin_flip_visual.usda | Componentized headful review composition for Griffin and FLIP |
| scenes/griffin_1_editor.usda | Clean derived headful Editor scene containing only the Griffin lander reference |
| vehicles/griffin_1.usda | Canonical integrated Griffin study lander composing the LunCoSim descent model and Griffin components |
| vehicles/flip.usda | Canonical FLIP study vehicle with mobility, chassis collision geometry, referenced visual components, EPS, and thermal networks |
| components/lander/ | Griffin bus, landing-leg visuals and dynamics, body collision geometry, tanks, panels, bells, and ramps |
| components/rover/ | Twin-local visual components for chassis, wheels, mast, and solar array |
| behaviors/griffin_1_flip_patrol.btxml | Griffin-local route tree targeting the deck approach, ramp exit, waypoints, and base site |
| environments/south_pole_surrogate.usda | DEM-backed NOBILE03 South-Pole environment |
| .cache/terrain/nobile03/ | Generated artifact bundle, reproduced by the native manifest recipe |
| docs/terrain-assets.md | Native manifest recipe, cache verification, and source provenance |
| scenarios/griffin_1_surface_ops.rhai | Single mission state owner, event routing, and phase sequencing |
| scenarios/tests/griffin_mission_evidence.rhai | Production one-shot verdict gate for route-start evidence after guidance release, including absent and false phase evidence |
| scenarios/tests/griffin_requirements.rhai | Twin-owned structural/parameter verdict and boundary checks |
| scenarios/tests/griffin_lander_requirements.rhai | Rhai observer for the standalone lander-component contract |
| scenarios/tests/griffin_bus_requirements.rhai | Component-owned Rhai gate for bus geometry, tank-support openings, and source-owned appearance |
| scenarios/tests/griffin_landing_legs_requirements.rhai | Component-owned Rhai gate for the four landing legs |
| scenarios/tests/griffin_propulsion_requirements.rhai | Component-owned Rhai gate for the seven-engine bell cluster |
| scenarios/tests/griffin_tank_requirements.rhai | Component-owned Rhai gate for the four propellant tanks |
| scenarios/tests/griffin_solar_requirements.rhai | Component-owned Rhai gate for solar geometry; mission-window placement and transit attitude/power evidence are tracked in the implementation gap report |
| scenarios/tests/flip_requirements.rhai | Rhai observer for the standalone four-wheel FLIP contract |
| scenarios/tests/flip_chassis_requirements.rhai | Component-owned Rhai gate for the FLIP chassis |
| scenarios/tests/flip_wheel_requirements.rhai | Component-owned Rhai gate for the four directional wheel stations |
| scenarios/tests/flip_sensor_power_requirements.rhai | Component-owned Rhai gate for the FLIP sensor mast and solar array |
| scenarios/tests/griffin_ramp_requirements.rhai | Rhai observer for independent port/starboard ramp topology, placement, geometry, and deployment checks |
| LunCoSim `sysml_requirement_checks` | Shared typed observation records, SysML source helpers, provenance linking, and structured verdict formatting |
| tests/griffin_requirements.usda | Minimal composed fixture for the Griffin contract test |
| tests/griffin_lander_requirements.usda | Minimal Griffin-only fixture for the lander-component gate |
| tests/flip_requirements.usda | Minimal FLIP-only fixture for the rover-component gate |
| tests/griffin_*_requirements.usda | Editor-authored, one-component lander verification fixtures |
| tests/flip_*_requirements.usda | Editor-authored, one-component FLIP verification fixtures |
| tests/griffin_ramp_requirements.usda | Griffin-only fixture for the independent ramp gate |
| requirements/griffin_requirements.sysml | Griffin integration subjects, system requirement usages, mission context, and aggregate verification |
| requirements/griffin_functional_requirements.sysml | Functional and mission-interface requirements, including payload and adapter-release constraints |
| requirements/griffin_visual_requirements.sysml | Griffin visual presentation and evidence requirements |
| requirements/griffin_mechanical_requirements.sysml | Mechanical and physical-interface requirements |
| requirements/griffin_simulation_accuracy_requirements.sysml | Simulation accuracy, landing stability, and determinism requirements |
| requirements/griffin_assurance_requirements.sysml | Provenance, authoring, and evidence assurance requirements |
| requirements/griffin_lander_requirements.sysml | Standalone Griffin lander-component SysML v2 contract for bus, legs, tanks, engines, and solar arrays |
| requirements/griffin_bus_requirements.sysml | Bus-owned SysML v2 requirements and verification case |
| requirements/griffin_landing_legs_requirements.sysml | Landing-leg-owned SysML v2 requirements and verification case |
| requirements/griffin_propulsion_requirements.sysml | Propulsion-owned SysML v2 requirements and verification case |
| requirements/griffin_tank_requirements.sysml | Tank-owned SysML v2 requirements and verification case |
| requirements/griffin_solar_requirements.sysml | Griffin-array-owned SysML v2 requirements and verification case |
| contracts/griffin-solar-geometry.md | Solar geometry acceptance, source-data boundaries and rotated-link rejection evidence |
| requirements/griffin_requirement_sources.sysml | Typed, requirement-ID-keyed source and rationale catalog for every mounted requirement definition |
| tools/verify_requirement_sources.sh | Read-only authoring/CI gate for catalog coverage and complete typed evidence records |
| tests/check_power_failure_rejection.py | External process/API driver for four deliberately broken power/thermal connections |
| tests/check_bus_failure_rejection.py | External process/API driver proving bus collision, mass-ownership and visibility fault rejection |
| requirements/flip_requirements.sysml | Rover-owned FLIP SysML v2 values and visual verification case |
| requirements/flip_chassis_requirements.sysml | Chassis-owned SysML v2 requirements and verification case |
| requirements/flip_wheel_requirements.sysml | Wheel-owned SysML v2 requirements and verification case |
| requirements/flip_sensor_power_requirements.sysml | Sensor/power-owned SysML v2 requirements and verification case |
| requirements/griffin_ramp_requirements.sysml | Dedicated Griffin ramp subsystem requirements, metric envelope, hinge contract, and independent verification case |
| twin.toml `[verification]` | Single registry binding each qualified SysML verification to its Twin scene, Rhai observer, and verdict channel |
| contracts/ | Part contracts, verification boundary, standards/gap audit, and typed authoring procedure |
| contracts/implementation_gaps.md | SysML standards alignment, workaround inventory, Rust/Editor feature gaps, and Griffin migration order |
| contracts/verification.md | Active verification boundary, current constraint slice, and open physical-interface evidence gap |
| tools/griffin_spec.rhai | Rhai compatibility projection of limits read from the SysML source |
| tools/griffin_requirements.rhai | Stable public contract API, visual-only and physical part/layout audits, payload/ramp gates, and typed live-edit gate |
| tools/check_landing_determinism.sh | Twin-local two-process harness comparing the Rhai landing trial at a fixed SI clock |
| tools/griffin_propulsion_builder.rhai | Main-engine and RCS assembly, feed topology, propellant mass properties and actuator plans |
| tools/griffin_power_builder.rhai | Electrical and thermal network assembly and source-derived ratings |
| tools/griffin_visual_builder.rhai | Presentation geometry, materials, collision proxies and exhaust rendering |
| tools/griffin_controls.rhai | Twin-local possession, handoff, and control briefing helpers |
| tools/griffin_surface_ramp_ops.rhai | SysML-targeted atomic ramp hinge command batches |
| tools/griffin_surface_mission_report.rhai | Bounded mission event trace, phase failure evidence, and final verdict |
| assets/models/LunCo/Actuation/SignedTorqueAllocator.mo | Reusable signed X/Y/Z RCS torque-to-valve allocator selected through the Griffin USD source-asset contract |
| ../../requirements/griffin-lander.md | Human-readable requirement IDs, provenance, and executable-check traceability |
| research/griffin_1_assumptions.md | Public facts, surrogate values, and confidence boundaries |
| handover.md | Detailed implementation and verification handover |
| instructions.md | Step-by-step setup and completion procedure |

Each component has the same three-part acceptance contract: its own SysML v2
file declares the requirement usages and verification case, its own Twin Rhai
observer performs read-only generic USD checks, and the existing Griffin-only
or FLIP-only fixture provides the composed stage. The observer is scoped to one
component even when the fixture contains its sibling visual components; no
combined mission gate can hide a component failure. Component packages reuse
canonical names/counts/dimensions from `griffin_lander_requirements.sysml` or
`flip_requirements.sysml` through qualified source-name attributes, so Rhai does
not carry a second geometry catalog. The same packages own the ordered metric
station datums; the builder and component observers both consume those lists
and the observers compare them with composed `xformOp:translate` values. The
generic evaluator rejects ambiguous short-name lookups instead of guessing and
indexes requirement/verification coverage once per report so detailed station
gates remain fast.

## Provision the NOBILE03 terrain

The downloadable Griffin Twin ZIP already contains the verified NOBILE03 TIF
and PDS3 label in `.cache/sources/nobile03/`, plus the processed heightfield in
`.cache/terrain/nobile03/materials/textures/heightmap.tif`. Extract the entire
folder, including `.cache/`, and open it in a compatible LunCoSim installation.
No terrain downloads or preprocessing are needed for the distributed archive.
The instructions below apply to source checkouts.

`Assets.toml` defines downloads, native processing steps and the complete
artifact bundle. Request `nobile03_dem` in LunCoSim, or use the native asset
manager as described in [terrain preparation](docs/terrain-assets.md).
Sources and generated artifacts stay under the Twin-local `.cache/`.

The study crop covers 2048 m at 4 m node spacing (513 × 513 nodes), centered
at latitude `-84.72672255` and east longitude `29.14428685`. LunCoSim reads the
source polar CRS and prepares a float64 local GeoTIFF, matching albedo and
coverage mask. The fixed vertical offset preserves the scene-local datum.
This center is a regional simulation anchor until the flight site is published.

## Build and run

Run from the LunCoSim repository root, which is the directory containing
Cargo.toml and assets/.

For clean lander authoring, open
`twins/astrobotic-griffin-1/scenes/griffin_1_editor.usda` in the headful
Assembly Editor. It derives only the reusable `vehicles/griffin_1.usda`
asset, so FLIP, the payload adapter, route markers, terrain payload, and
mission/tutorial scenario do not obscure the lander. Keep that scene for
visual authoring; use `scenes/griffin_1_surface_ops.usda` for integration and
runtime acceptance.

The mission completion report reads the route task's `route_started` phase
evidence. `route_engaged` records current guidance authority and is released
when the route finishes. The one-shot
`scenarios/tests/griffin_mission_evidence.rhai` gate runs through `RunRhai`
after the Twin is mounted and checks completed, active, false and missing
route-start evidence through the report's own structured check.

Opening the Twin starts `scenes/griffin_1_surface_ops.usda`, the maintained
Griffin/FLIP surface-operations scene with mission controls and the powered
landing sequence.

The [motion contract](contracts/flip-motion-runtime.md) and its positive/negative
production gates qualify controlled stopping. The separate
[Moon presentation](docs/moon-presentation.md) retains its physical site observer
and surface data while hiding the local terrain mesh and leaving FLIP inactive.

For Griffin work, open the integrated `vehicles/griffin_1.usda` source through
`scenes/griffin_1_editor.usda`; its visual components remain replaceable assets
under `components/lander/`. Edit one component at a time through a dry Rhai
plan and typed Editor batch, then inspect the composed result. Open
Open `vehicles/flip.usda` to edit the integrated FLIP vehicle. Its chassis,
wheel, suspension, mast, and solar geometry are referenced component assets
under `components/rover/`; vehicle-level physics and visual placements stay in
the same composed FLIP stage.
Follow the repository-local
[`interactive-component-authoring`](../../skills/interactive-component-authoring/SKILL.md)
cycle: one component plan, one Editor batch, one projection/readback, one
focused visual check, and one Rhai/SysML gate before moving on. The Twin
`griffin_visual_builder` library is a dry-plan and typed-apply facade; use its
component-scoped entry points for the current task rather than applying a whole
vehicle recipe. Each operation is journaled and saved through the Editor; never
rewrite scene or component USDA text by hand. Ramp geometry and FLIP wheel-path
verification remain tied to their shared SysML interface datums.

The combined `scenes/griffin_flip_visual.usda` review scene uses a visible,
non-colliding square `Ground/FlatReviewSurface` Plane at the local zero datum.
It explicitly owns the `flat-site` terrain role required by the site-to-globe
handoff. Vehicle and shock-body dynamics and their mechanical joints are disabled for
this unloaded shape review. Enabled joints between static bodies cannot be
admitted by the physics runner. The mission scene uses the source-backed
`environments/south_pole_surrogate.usda` DEM and physical terrain contacts.
The review retains that environment's shader/material references with its DEM
terrain disabled. To repair
or reapply this contract in a live Editor document, use the Twin-local
`griffin_visual_builder::apply_standard_terrain(doc_id, "@root@",
"/GriffinFlipVisual", parent_generation)` entry point through `RunRhai`; it
is idempotent, generation-checked, undoable, and persists through
`SaveDocument`. The visual Rhai gate verifies the terrain prim and shader
identity, so a flat proxy cannot silently replace the standard terrain.

`assembly_builder` remains the shared LunCoSim tool library. Do not copy it into
the Twin: a Twin-local file with that name would shadow the generic policy and
silently diverge from the shared authoring substrate.

### Build

On native Windows, the current EOP-data build helper expects the Unix date
utility. If Git for Windows is installed, build with its utility directory
temporarily prepended to PATH:

    $env:PATH = 'C:\Program Files\Git\usr\bin;' + $env:PATH
    cargo build -p lunco-luncosim --bin luncosim

The PATH change is process-local and does not change the repository.

### Parse/lint the Twin files

    .\target\debug\luncosim.exe --validate twins\astrobotic-griffin-1\requirements\griffin_requirements.sysml twins\astrobotic-griffin-1\requirements\griffin_lander_requirements.sysml twins\astrobotic-griffin-1\requirements\flip_requirements.sysml twins\astrobotic-griffin-1\requirements\griffin_ramp_requirements.sysml twins\astrobotic-griffin-1\requirements\moonbase_project_requirements.sysml twins\astrobotic-griffin-1\vehicles\griffin_1.usda twins\astrobotic-griffin-1\vehicles\flip.usda twins\astrobotic-griffin-1\environments\south_pole_surrogate.usda twins\astrobotic-griffin-1\scenarios\griffin_1_surface_ops.rhai twins\astrobotic-griffin-1\scenarios\tests\griffin_lander_requirements.rhai twins\astrobotic-griffin-1\scenarios\tests\flip_requirements.rhai twins\astrobotic-griffin-1\scenarios\tests\griffin_ramp_requirements.rhai twins\astrobotic-griffin-1\tools\griffin_controls.rhai

All supported source files listed above must report OK; `.btxml` is intentionally
omitted because the current generic validator does not yet support that
extension. The Twin requirements test below is the composed-stage check rather
than a text-only parse. The Rhai test also validates the same SysML source
through `ValidateSysml` before checking USD facts.

The separate typed provenance catalog is covered by a read-only authoring gate:

    bash twins/astrobotic-griffin-1/tools/verify_requirement_sources.sh

It compares requirement IDs from the owning Griffin, FLIP, and Moon Base
SysML documents with `RequirementEvidence` usages and checks that every usage
has a typed requirement ID, qualified requirement, source reference, and
rationale. This complements the runtime qualified lookup; it does not copy
those values into the Twin manifest or the Rhai check table.

### Run the Twin requirements test

The Griffin-specific structural lint is a Rhai tool owned by this Twin. It
checks the composed wrapper rather than parsing USDA text, and the test fixture
does not load terrain, FLIP, guidance, or the mission timeline:

    target/debug/luncosim test --scene /home/rod/Documents/models/lunar-base-model/twins/astrobotic-griffin-1/tests/griffin_requirements.usda --verification Griffin1Requirements::Verify_GriffinRequirements --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0

The `[verification]` registry in `twin.toml` is the only execution binding:
the qualified SysML verification name selects the Twin-relative `.usda` scene,
`.rhai` observer, and expected verdict channel. The production runner rejects
an unknown, duplicate, unindexed, or mismatched mapping before starting the
simulation. Keep the requirements and verification declarations in SysML;
the registry contains no thresholds or copied requirement values.

Propulsion runtime entries include `GriffinFunctionalRequirements::Verify_GriffinGncHandoff`,
`GriffinPropulsionRequirements::Verify_GriffinEngineOut`,
`GriffinPropulsionRequirements::Verify_GriffinFuelExhaustion`,
`GriffinPropulsionRequirements::Verify_GriffinOxidizerExhaustion`, and
`GriffinPropulsionRequirements::Verify_GriffinRcsRuntime`. Each selects its
production fixture and observer. The GNC case covers selection without interrupting
powered automatic descent, first-input manual takeover, neutral manual hold and
explicit GNC disconnect/reconnect. The case covers the startup/handoff slice;
the system mission case still owns full surface-sequence acceptance.

Mission and source-backed observers declare the active mount's
`sysml.twin-analysis` readiness input through `twin_source_identity()`. Dependency planning
only discovers identities; source-selected latch and isolation access is
registered at `on_start` after analysis is ready. Tools use the active Twin's
revision-pinned SysML model, including after reopening the same Twin.

The same tool runs against the open headful Editor document through
`griffin_requirements::lint_live(doc_id, "/Griffin1")` for the aggregate gate or
`griffin_requirements::part_report_live(doc_id, "/Griffin1")` to inspect each
part and its known/TBD parameter status. The report checks named geometry
ownership, so an inherited substitute cannot hide a hidden Griffin wrapper. Use
`griffin_requirements::layout_report_live(doc_id, "/Griffin1")` for exact
inventory, signed-side placement, symmetry, body-shape, leg-attachment, and
legacy-proxy checks. Use
`payload_limit_live` before accepting a payload load and
`apply_ramp_deployment` for a command-limited typed ramp edit. The full
active/planned requirement matrix is in `contracts/checks.md`; planned checks
are intentionally not represented as passing. Re-run
`lint_live` after the projection advances; do not close or reload the document
between edit and inspection.

Run the isolated component gates with the same fixed-clock settings:

    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_lander_requirements.usda --verification GriffinLanderRequirements::Verify_GriffinLanderRequirements --verdict-channel GRIFFIN_LANDER_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_bus_requirements.usda --verification GriffinBusRequirements::Verify_GriffinBusRequirements --verdict-channel GRIFFIN_BUS_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_landing_legs_requirements.usda --verification GriffinLandingLegRequirements::Verify_GriffinLandingLegRequirements --verdict-channel GRIFFIN_LANDING_LEG_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_propulsion_requirements.usda --verification GriffinPropulsionRequirements::Verify_GriffinPropulsionRequirements --verdict-channel GRIFFIN_PROPULSION_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_tank_requirements.usda --verification GriffinTankRequirements::Verify_GriffinTankRequirements --verdict-channel GRIFFIN_TANK_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_solar_requirements.usda --verification GriffinSolarRequirements::Verify_GriffinSolarRequirements --verdict-channel GRIFFIN_SOLAR_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/flip_requirements.usda --verification FlipRequirements::Verify_FLIPComponentRequirements --verdict-channel FLIP_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/flip_chassis_requirements.usda --verification FlipChassisRequirements::Verify_FLIPChassisRequirements --verdict-channel FLIP_CHASSIS_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/flip_wheel_requirements.usda --verification FlipWheelRequirements::Verify_FLIPWheelRequirements --verdict-channel FLIP_WHEEL_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/flip_sensor_power_requirements.usda --verification FlipSensorPowerRequirements::Verify_FLIPSensorPowerRequirements --verdict-channel FLIP_SENSOR_POWER_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_ramp_requirements.usda --verification GriffinRampRequirements::Verify_GriffinRampRequirements --verdict-channel GRIFFIN_RAMP_REQUIREMENTS --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_ramp_flight_stow.usda --verification GriffinRampRequirements::Verify_GriffinRampFlightStow --verdict-channel GRIFFIN_RAMP_FLIGHT_STOW --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0
    luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_ramp_touchdown_geometry.usda --verification GriffinRampRequirements::Verify_GriffinRampTouchdownGeometry --verdict-channel GRIFFIN_RAMP_TOUCHDOWN_GEOMETRY --max-ticks 120 --tick-hz 60 --threads 1 --jitter 0

The fixtures deliberately load one vehicle at a time, while each registered
observer scopes its checks to one component. A component gate is not replaced
by the combined visual gate: it is the evidence that a bus, leg set, engine
cluster, tank set, solar array, chassis, wheel set, sensor/power assembly,
lander, rover, or ramp can be reviewed and diagnosed independently.

### Check landing divergence

`requirements/griffin_simulation_accuracy_requirements.sysml` owns the
post-touchdown stability horizon, observation cadence, four-leg-contact
predicate, and speed/drift/upright-axis bounds. The integration source owns the
separate repeatability tolerances. The Rhai contract test
(`scenarios/tests/griffin_surface_ops_contract.rhai`) detects physical
touchdown, samples the composed lander every ten fixed ticks for the next 60
seconds, and emits a `GRIFFIN_LANDING_STABILITY` verdict plus a
`GRIFFIN_LANDING_STABILITY_METRICS` JSON line. Run two fresh processes with the
same scene revision and compare those metrics:

The 2026-10-01 fixture retains the production `Scenario/Mission` and mounts
its read-only stability observer under a separate `LandingStability` owner.
LunCoSim attaches one generic program per owner; placing both programs under
`Scenario` suppresses both. The former fixture replaced the mission and never
armed guidance, so its zero-throttle descent could not establish a powered
landing verdict. The older 390-second no-touchdown diagnostic is historical,
not acceptance evidence for the updated fixture. A previous owned production
run observed touchdown and handoff; the full stability window remains pending.

    LUNCOSIM_BIN=/path/to/terrain/target/debug/luncosim \
      twins/astrobotic-griffin-1/tools/check_landing_determinism.sh

The default run bound is 30,000 fixed ticks (500 simulated seconds), long
enough for the observed descent duration plus the required stability window.
Set `GRIFFIN_LANDING_MAX_TICKS` to override it for focused diagnostics.

The harness is deliberately not a second physics implementation: it only
orchestrates two existing `luncosim test` invocations and applies the tolerances
read by Rhai from SysML. A failing command is evidence of run-to-run divergence
or a stability-limit violation, not a hidden pass.

### Componentized visual authoring

The visual review composition is intentionally not a CAD or B-rep deliverable.
Each visible subsystem is a referenced USDA component with its own stable
children and SI geometry. `tools/griffin_visual_builder.rhai` exposes:

* component-scoped `*_plan_for(...)` functions for one dry operation list;
* component-scoped `apply_*_component(...)` functions for one journaled
  `ApplyUsdOps` change set;
* aggregate plans only for inspection or a deliberate, reviewed rebuild.

The Griffin helper uses the generic LunCoSim `assembly_builder`/`assembly_edit`
surface, accepts Twin-local `twin://` references, and requires the parent frames
to be present before submission. The live Editor remains open; after each
small command is acknowledged, query the same document generation, inspect the
focused preview, and run the owning component gate. The aggregate
`griffin_flip_visual.rhai` gate verifies the canonical Griffin and FLIP vehicle
references after component edits. Wheel FWW-006 checks the shared suspension
component's type, metric offset/scale, render purpose, and disabled collision.
FLIP wheel stations and their component visuals live in `vehicles/flip.usda`;
the typed station identities and dimensions come from FlipRover SysML.

Assembly identities are read from typed SysML enumerations (`landingLegInstances`,
`tankInstances`, `rampInstances`, `solarArrayInstances`, and
`mainEngineInstances`) at test time. FLIP's own wheel identities remain owned
by its source model.
This keeps the component decomposition and the requirement source aligned
without baking a second identity catalog into Rhai. The test emits a
structured `<channel>_EVIDENCE` event before its normal
verdict line so the result can be paired with a same-generation composed query
and frame.

For the render-only Editor document, use
`griffin_requirements::visual_report_live(doc_id, "/Griffin1")`. It reports the
authored document generation, Edit perspective, SysML source revision,
component roots, leg/panel station transforms, and ramp load-path children.
The physical `lint_live`/`layout_report_live` functions remain intentionally
separate because the render document does not own flight mass or colliders.

The Twin scenario now calls `griffin_requirements::runtime_report((), root)`.
That report validates the Twin SysML source set and checks for the selected
`Verify_GriffinRequirements` case. The shared evaluator executes the supported
SysML constraint subset; Rhai binds composed observations and still owns
structural predicates whose generic USD-provider migration remains open.
The report distinguishes the authored requirement-check catalog from results
actually measured in this run. Payload and ramp boundary rows use their
focused SysML verification cases. The current suite checks every registered manifest component
individually, verifies the relational layout report, executes the Moon Base SI
metric/metres/Y-up contract, validates the metres/Y-up policy catalog, and
exercises both sides of the payload and ramp limiter boundaries. These results
do not imply that every requirement in the catalog was verified. Run it
through the already-running headful session with
the `RunScenario`/`RunRhai` API path; do not launch a second simulator just to
execute the suite.

### Run the scene

    .\target\debug\luncosim.exe --scene twins\astrobotic-griffin-1\scenes\griffin_1_surface_ops.usda

The old sandbox binary is not the target for this Twin. Use the production
luncosim binary. The Twin default is the surface-operations scene;
explicitly select `griffin_1_surface_ops.usda` for powered landing and its
mission controls.

The Griffin wrapper keeps attitude command inputs and valve activities in USD.
`AttitudeActuation` selects the generic `SignedTorqueAllocator.mo` through
`info:sourceAsset`; Rhai does not duplicate its equations. The altimeter wrapper
also authors raw ray-return output ports, so composed USD wiring supplies the
sensor evidence consumed by Modelica navigation.

The mission GNC scope also wires the generic `any_leg_contact` signal. This is
what allows the reusable controller to request a physical go-around when a
leg touches down outside the marked target; it is not a scripted pose reset.

### Run the bounded headless check

    .\target\debug\luncosim.exe test --scene twins\astrobotic-griffin-1\scenes\griffin_1_surface_ops.usda --max-ticks 120000 --tick-hz 60 --verdict-channel GRIFFIN_SURFACE_OPS

Exit code 0 means the Rhai scenario emitted PASS. Exit code 1 means a
terminal runtime or scenario failure. Exit code 2 means the bound expired
without a verdict. The outer ceiling above is 2,000 simulated seconds, a run
budget rather than a physical acceptance limit. For a focused landing
diagnosis use `--max-ticks 20000` (333.3 seconds). The authored
`Griffin1Lander::landingPhaseTimeoutS` is 300 seconds: the old 14,400-tick
command stopped at 240 seconds, before its landing watchdog could report a
structured failure. Earlier runs without touchdown remain unaccepted, but
that shortened horizon does not prove a completed landing-phase verdict.
The larger ceiling allows the watchdog and later mission phases to run;
it does not relax any contact, attitude, velocity or event predicate.
Keep the failure evidence from `griffin_surface_ops::landing_gate_report()`
with the run while tuning the generic guidance/physics boundary.

## What the MVP demonstrates

The current stable boundary demonstrates:

1. A Twin-local package resolves through twin:// references.
2. Griffin and FLIP are reusable USD wrappers, not Rust-only entities.
3. The lander owns its Modelica propulsion, attitude, sensor, and touchdown
   contracts.
4. The mission scene owns guidance wiring, landing target, camera, hidden route
   waypoints, and mission metadata.
5. The Griffin wrapper carries source-backed values useful for integration:
   625 kg payload capacity, four landing legs, seven main engines, and an
   octagonal payload deck. It composes the three adjacent solar-array faces
   shown in Griffin-1 integration imagery through one reusable referenced
   panel component. Their installed widths derive from ordered bus-rail pairs;
   stations and supports remain visual-study values. The four-tank set is
   also a Twin study assumption, not published flight configuration data.
   The wrapper includes a top-deck adapter and two optional ramps with paired
   rails. Six standard fixed joints lock the ramp sections in their transport
   pose. The authored deployment sequence releases each source-paired middle,
   toe and root latch immediately before commanding that section; a full
   scene reload restores them. Missing latch topology ends deployment with
   a diagnostic. Geometry, mass properties, and mechanism details remain non-flight
   surrogates.
6. The canonical FLIP vehicle uses the public four-wheel skid-steer
   architecture (fixed-axis wheels, independent left/right drive) with chassis
   collision geometry, explicit wheel assemblies,
   a rear-deck solar-panel proxy, motor/gearbox, finite-EPS, and motor-thermal
   Modelica contracts. Geometry, mass, and mobility values remain study
   assumptions until the FLIP ICD is available.
   FLIP uses zero global linear damping in lunar vacuum; its tires own ground
   resistance.
7. The surface environment uses a typed `LunCoTerrainAPI`/DEM layer wired to
   the processed LROC NOBILE03 crop; the old flat `Ground` fixture is inactive.
8. The Rhai task tree expresses descent event waits, the selected direct-deck or
   optional-ramp egress path, adapter-joint release, and a post-release
   surface-transit → base-site route.
   The close-spaced transit and base-arc route targets are authored to keep the
   current four-wheel proxy on a feasible turn path. Ramp approach and ramp
   exit remain authored route actions, but are not used as pre-release mission
   gates because an attached payload can own those sensors.

The active scene now keeps FLIP on a scene-level fixed top-deck adapter joint
during descent, confirms the authored egress path, then removes the live
adapter joint before the rover route begins.
Fixed-joint cargo is prevented from consuming route sensors before that
release. The ramps span the deck datum to the terrain plane and carry paired
edge rails. Astrolab's public material describes direct top-deck egress, so the
ramp branch is an optional Griffin study assumption rather than a FLIP ICD.
Both the review composition and test fixtures reference the canonical
`vehicles/flip.usda` vehicle.
The generic joint regression and the isolated FLIP adapter release now pass:
the live detach retires the native joint and graph edge (7 → 6), leaves the
28-body/30-collider population unchanged, wakes the released endpoint, and
stays topologically stable over the post-release observation window. Full
surface-route acceptance still requires the authored release input and route
arrival events; no timer-only PASS was added.

For long-run slowdown triage, sample the generic physics snapshot at phase
boundaries from the Rhai console:

    query("PhysicsPerformance", #{})

Compare `step_time_ms` with `bodies`, `colliders`, `joints`, and
`joint_graph_edges`. A detach must remove the native joint and graph edge while
leaving the body/collider population unchanged; a rising step time with stable
counts is solver/contact cost, while rising counts indicate lifecycle churn.
The isolated Rhai joint regression asserts this topology invariant.
The mission scenarios also declare exact event subscriptions, so high-rate
collision pulses are not repeatedly entered into their Rhai `on_event` hooks.

The former compound-child contact limitation is superseded by the saved native
landing, articulated-ramp and solar-stock contact results. The current
[reconstruction basis](../../research/griffin_1_vehicle_spec.md) separates public
hardware evidence from study parameters and historical configurations. The
[complete review](contracts/griffin-complete-review-2026-10-23.md) records current
release, geometry and subsystem verification boundaries.

## Interactive control contract

Powered descent arms only after landing-state and assembly-mass preflight.
Initial pilot possession does not suppress arming: the Modelica `piloted`
mux keeps the pilot's throttle in authority until control is released.
RECONNECT GNC then returns command authority to the armed guidance without
overwriting pilot inputs. Startup arming preserves a possessed lander's camera;
an already landed mission remains disarmed. The production
`tests/griffin_gnc_toggle.usda` gate covers initial possession, zero-throttle
authority, airborne ignition after reconnect, and subsequent HUD handoffs.

The mission starts with an explicit persistent control brief. Click the
vehicle in the viewport to possess it; the Command Deck and vehicle HUD remain
the authority/status surface. The Twin-local `griffin_controls` library also
provides `control_lander()`, `control_rover()`, and `release_control()` for
the Rhai console. While FLIP is possessed, the
standard vessel HUD shows its telemetry and the route program button, which
runs or stops FLIP's operator route. Alt+left-click adds a route point to that
route even before possession when it is the scene's unique route. Manual drive
input takes control back from both the operator route and the automatic mission
route. Mission completion releases its guidance inputs. Route points
are runtime edits and are not saved (`usd.runtime_persistence` is false).

The controller's configured bindings command lander pitch, roll, yaw, thrust
and release, or FLIP drive, skid-turn, brake and route action. The vehicle HUD
shows the current input hints. A/D alone pivots FLIP. Hold W or S with A/D
to turn while driving. Faster travel widens the turn, and releasing A/D
settles the yaw. Space brakes the wheels. See the [steering and wheel-force
model](contracts/flip-motion-runtime.md#manual-steering-and-lateral-wheel-force).
Manual driving takes over from route guidance;
the mission route remains a visible phase after adapter release.
The mission starts on the lander follow camera. After that no mission phase or
HUD action moves the camera (DISCONNECT TETHERS included); click Griffin or
FLIP to possess and view it. The one exception is the GNC disconnect, which
binds the operator, and therefore the view, to Griffin for manual flight.
Starting or stopping FLIP's operator route also retires automatic mission
driving, so the mission cannot re-enable guidance after the HUD stop.

The default scene includes the shared procedural starfield and physical Sun
disk, driven by its existing celestial Sun. Native W/S, A/D and Space press and
release acceptance is available while FLIP is possessed:

```sh
python3 scripts/api/test_flip_manual_controls.py --api 4117 \
  --twin /home/rod/Documents/models/lunar-base-model/twins/astrobotic-griffin-1
```

Run the command from the LunCoSim checkout against your own ready session. Its
assertions live in `scenarios/tests/flip_manual_controls.rhai`; the driver
delivers native window events and releases every test key before returning.
`scenarios/tests/griffin_operator_route_handoff.rhai` tests this handoff after a
fresh scene reload while mission guidance is still active after detachment.
Open the exact scene document and add a transient waypoint through the route
editor. Attach the observer to `CameraTrack` with the waypoint's absolute
`point_path` as a launch parameter, then request normal ramp unfolding and
rover release after touchdown. It checks HUD start/stop, 120 ticks of disabled
guidance, and native W press/release without another possession.

The controls are a study interface, not a claim about the flight command
dictionary. The generic simulator still owns possession, input routing,
autopilot authority, and release semantics.

## Next required data

Replace the surrogates in this order:

1. Mission configuration: final launch window, landing site frame, landing
   coordinates, epoch, and mission timeline.
2. Griffin vehicle: dimensions, mass properties, propulsion thrust curve,
   propellant loads, attitude-actuator limits, leg geometry, and landing
   qualification thresholds.
3. FLIP: as-built dimensions, wheel/suspension geometry, mass properties,
   tire/traction model, actuator limits, battery, solar, thermal, payload
   interfaces, and command/telemetry dictionary.
4. Surface: registered DEM, slopes, illumination, hazards, regolith
   parameters, and a frame-transform validation report.
5. Operations: release mechanism, landed-state authority handoff, route,
   communications delays, power/thermal constraints, and payload activities.

Every replacement must update research/griffin_1_assumptions.md and add a
verification result that distinguishes sourced data from inferred values.

### 2026-10-01 static review contract checkpoint

The flat review surface and FLIP panel telemetry binding now report zero runtime
errors and warnings in a fresh owned session. The combined visual fixture passed
124 checks at tick 8 against terrain binary `67c2d91b-dirty`; source revision
`2502209739513201842`. Its unloaded bodies also disable their 24 mechanical
joints through `physics:jointEnabled=false`, leaving the production vehicle
mechanism unchanged. The current rendered review was inspected after readiness
reported no holds or pending work. These are shape and authoring checks; sustained
landing and rover egress remain separate acceptance work.

The pad observer compares the cooked cylinder radius and half-height to the
visible cylinder schema dimensions. A `conservative_geometry_envelope` is a
transformed local bounding box; its horizontal half-extents grow by sqrt(2)
under a 45-degree yaw and therefore cannot be treated as cylinder radii.
The current collider/visible dimension deviation is zero. Combined checks now
follow the physical shock tubes and derive visible solar members from the same
installed cell-count helper as the solar fixture.

### 2026-10-01 loaded linkage diagnostic

The closed-leg linkage cannot accommodate the former 150 mm compression:
its derived dead-center limit is 121.12 mm. The source now limits compression
to 50 mm, estimates spring stiffness and damping from the linkage's 3.27427
nominal leverage, and rejects plans that reach the triangle-closure limit.
The analytical basis and uncertainty are recorded in the landing-leg SysML
and `requirements/griffin-size-evidence.md`.

The owned fixed-clock diagnostic with these estimates detected touchdown at
155.216667 s and guidance handoff at 155.316667 s. Middle-ramp unfolding began
about two seconds later, followed by a physics escape and failed middle-section
settlement. The 200 s run ended NO-VERDICT on the stability channel: its original
observer missed the short touchdown pulse between ten-tick samples. The observer
now latches the source-scoped qualified touchdown event as well as sampled state.
Neither the revised observer's full horizon nor deployed-ramp stability/egress
is accepted. Next investigation must inspect the measured unfolding sweep and
collision pairs; disabling collision or weakening settlement limits would not
resolve the mechanism fault.

Landing gear collision geometry is derived from its composed Cube/Cylinder
members by `griffin_visual_builder::landing_gear_collision_plan`. Moving braces,
piston, pad, and plate belong to the leg rigid body; mounting hardware and the
shock barrel belong to the lander body. Compose suspension/visual geometry
changes before deriving collision proxies from that revision. The footpads
retain nonlinear CCD against the sampled terrain collision mesh.

Engine-off impact acceptance uses `tests/griffin_engine_off_impact.usda` and
`GriffinSimulationAccuracyRequirements::Verify_GriffinEngineOffImpact` with
verdict `GRIFFIN_ENGINE_OFF_IMPACT`. It observes a zero-throttle ballistic drop
that lands faster than the engine's 10 m/s crash speed, the engine's crash
judgment, one warning and the complete coupled pause under `structural-crash`. The [GR-040 contract](contracts/griffin-contact-validity.md)
states the study cutoff and qualification scope. Survivable impact absorption,
footpad clearance and suspension hard-stop travel outside that model envelope
require separate qualification.

`tests/griffin_rover_leg_collision.usda` drives the real FLIP into the
landing gear along its driven forward axis (-Z) with normal operator controls. The
`GRIFFIN_ROVER_LEG_COLLISION` verdict checks every structural proxy against its
composed source and requires powered motion, contact, collision response, and
bounded penetration: at most 5 mm at the peak and 1 mm at the last touching contact.
The landing legs and FLIP's solar mechanism author `physxRigidBody:enableCCD`, and
FLIP's physical wheels use it by default, so thin members remain swept at driving
speed. FLIP's chassis does not.

Landing-gear regeneration has two authored phases: apply
`griffin_visual_builder::axial_landing_gear_plan` to update source geometry,
body mass and joint frames from SysML; after that document generation composes,
apply `landing_gear_collision_plan` to derive the 40 leg contact proxies.
The deck is regenerated separately with `physical_top_deck_collider_plan`. Primitive proxies
use `LunCoDerivedGeometryAPI` and `lunco:derived:source`. A stale proxy rejects
physics admission; update source and regenerate before running the scene.

Impact verification samples every physics tick, including footpad centers, and
asserts native penetration, hard-stop travel and final four-leg support against
the authored numerical tolerances. Rover verification reads admitted collider
source paths on each intended body and exact rover-leg narrow-phase contacts,
including the rover wheels, then bounds physical penetration and requires a
real collision impulse from an identified admitted structural member during
the drive. The rover gate verifies all 40 gear colliders on their actual native
bodies, including fixed mounting hardware. Acceptance uses the actual finite
collision envelopes throughout the driven route.

The mission hint, objectives, and mechanism buttons share the explicit
`griffin-controls` scene HUD card. It uses the application's View-only default;
Build and Editor hide the entire card and its input. Scenario and tool callbacks
address that same identity. Replacing its actions retires the old callback lease,
and scene reset or Twin close removes its card and bindings. Tutorial guidance
uses independent script-owned cards and authored perspective scope.
