# FLIP motion acceptance

The motion observer samples the native panel angle, relative angular velocity
and controller setpoint on every driving, braking and stopped-dwell tick. It
fails on unavailable or nonfinite samples or on the SysML-owned holding error
and rate bounds. The positive gate has 45 checks, including source acceptance.

The panel is a 15 kg rigid body on a torque-limited revolute hinge. Its angular
drive uses stiffness 20 N·m/degree and damping 3.5 N·m·s/degree (1145.916 N·m/rad
and 200.535 N·m·s/rad) with a 60 N·m torque cap, giving a planar damping ratio of
0.96 about the 9.524 kg·m² hinge inertia. `tests/check_flip_panel_response.py`
integrates the reduced planar holding response at the 82-degree deployment under
±3 m/s² chassis acceleration and checks it against the SysML bounds of 3 degrees
and 15 degrees/s. These are simulator tuning values, not supplier actuator data.

`requirements/flip_motion_requirements.sysml` owns the reconstructed rover's
motion-study envelope and `Verify_FLIPMotion` binding. These are simulator
acceptance values, not supplier braking specifications. USD owns friction,
brake authority, mass and damping; the observer does not tune them.

`scenarios/tests/flip_motion.rhai` establishes the prescribed measured entry
speed in each direction. It checks native wheel roll, render alignment and
upright posture, then applies the physical brake. A stop must satisfy the
distance limit and the deadline derived from its measured entry speed,
minimum average deceleration and response allowance. A stopped dwell checks
speed and drift before reverse motion or completion.

The required `FMR001_DirectionEnvelope` constraint evaluates each direction's
measured travel, minimum wheel rate/render alignment, upright posture, entry
and stopped speeds, stopping time/distance, dwell peaks and panel peaks against
the same `MotionStudy` values. Both directions must complete the native control
procedure. Typed telemetry observations retain the source revision and sampled
tick interval. Missing phase observations remain unavailable to the evaluator;
they cannot become zero-valued passing measurements. Structured requirement
evidence is emitted on `FLIP_MOTION_ACCEPTANCE` before the terminal motion
verdict. The source catalogue links this requirement to this study procedure,
without presenting its envelope as supplier braking data.

The observer acquires the authoritative local embodiment through the shared
possession command so held semantic intents use its native controller binding.
Its helper import is relative to the observer's mounted source. The gate runs
through the production headless scene-test runner as well as an interactive scene.

All observations finish through `FLIP_MOTION_COMPLETE`, including setup,
command, motion, stopping and dwell failures. Failure messages include the
applicable measurements and bounds. `FLIP_MOTION_METRICS` retains
the source-owned configuration and both directions' observations.

The fixture explicitly authors `inputs:apply_brake`. The qualification driver
forks that document and changes this stimulus to false, so it must detect a
real failed physical stop and publish a terminal failure. It does not replace
the physical response or inject a passing verdict. See [test commands](../tests/README.md).

## Manual steering and lateral wheel force

Astrolab identifies FLIP as a four-wheel skid-steer rover. Turning requires a
difference between the left and right wheel speeds. During a pivot the front
and rear wheels must scrub sideways in opposite directions relative to the
ground. The chassis centre can translate much less than an individual wheel
contact. A turn therefore gives no reason to require zero wheel slip or to
accept sustained sideways chassis motion after the driver releases steering.
[Walker, Randell & Shar, LPSC 2026, abstract 1874](https://www.hou.usra.edu/meetings/lpsc2026/pdf/1874.pdf)
and [Yi et al., IEEE Transactions on Robotics, 2009, §§I–II](https://jingangyi.rutgers.edu/pdfs/IEEETRO_2009.pdf)

### Required behavior on Griffin terrain

The limits below apply to the manual steering fixture on the NOBILE03 terrain,
on a starting grade of about 4.6°. They are engineering acceptance values for
this Twin. The mass model uses Venturi’s 450 kg rover specification. Astrolab’s
480 kg figure describes the launch allocation. [Venturi FLIP specifications](https://venturi.space/en/rovers/)
and [Astrolab mission paper](https://www.hou.usra.edu/meetings/lpsc2026/pdf/1874.pdf)

| Requirement | Input and expected response |
| --- | --- |
| FMR-002 · Wheel loading and grip | Brake for 3 s. Over the last second, the mean sum of the four wheel normal reactions shall be within 5% of 729 N. Each wheel shall develop lateral force during rolling, oppose lateral slip in a pivot under drive torque, and show positive modelled sinkage. Individual wheel loads may differ on a grade or during a turn. |
| FMR-003 · Pivot, cancellation and release | With throttle released, hold A+D together for 1 s. Peak absolute yaw rate shall stay below 0.02 rad/s. Hold D or A separately for 3 s. The nose shall turn toward that key, exceed 0.12 rad/s in the commanded direction at the endpoint, and stay below 0.35 rad/s peak yaw and 0.15 m/s peak chassis lateral speed and 0.20 m/s peak absolute forward speed. At 2 s after key release, absolute yaw rate shall be below 0.025 rad/s. |
| FMR-004 · Moving turn and recovery | After at least 4 s of W or S, establish an entry speed above 3 m/s within 6 s and enter a 3 s W+D or S+A turn with absolute entry yaw below 0.035 rad/s. Exit above 3 m/s in the same travel direction and above 0.015 rad/s yaw in the commanded nose direction. During the arc, peak absolute yaw shall stay below 0.13 rad/s and peak chassis lateral speed below 0.50 m/s. Two seconds after D release with W held, absolute yaw shall be below 0.03 rad/s and lateral speed below 0.15 m/s. After braking for 8 s, both longitudinal and lateral speed components shall be below 0.05 m/s in magnitude. |
| FMR-005 · Physical validation, open | Before claiming FLIP-specific handling accuracy, compare independent representative wheel-force and vehicle-motion data with predictions under matched conditions and predeclared error bands. The measurements needed are listed below. |

Steering release commands zero yaw and allows the rover to coast. Space brakes
the wheels. In reverse, A still commands the nose to turn left. The manual
controller requests at most 0.30 rad/s at low speed and 0.30 m/s² divided by
speed above 1 m/s. At 4 m/s this gives 0.075 rad/s, or a nominal 53 m turn
radius if the rover tracks the command in steady motion with negligible
sideslip. The Modelica yaw controller uses proportional and bounded integral
feedback during a held steering command. Release removes the integral
contribution and damps measured yaw before returning to coast. The common
drive demand is reduced when necessary to preserve the requested differential
within the two motor command limits. During A/D with zero throttle, a
second proportional-integral loop uses the chassis heading and velocity
to regulate signed forward speed to zero. It releases that longitudinal
hold when the steering command ends. The motors and terrain reactions
determine the achieved turn.

### Wheel force on regolith

The current engineering-study model uses the Modelica
`LunCo.Mobility.RegolithWheelContact` law in the simulator's native implicit
wheel solve. Each contact carries a share of the whole wheel load, and
the model uses the actual support-relative hub and tread velocities.
Its shear-mobilization law is independent of commanded drive torque.
The native solver calls the same prepared algebraic Modelica kernel for
trial axle speeds and for the accepted reaction.

| Geometric yaw | Side force / normal load |
| --- | ---: |
| 0° | 0 |
| 5° | 0.24496 |
| 10° | 0.37195 |
| 15° | 0.481 |
| 25° | 0.517 |
| 40° | 0.533 |
| 65° | 0.809 |
| 85° | 1.266 |
| 90° | 1.107 |

These are averages of the measured WES side-force/load ratios at each
angle near 1.3 m/s, with single observations at 65°, 85° and 90°.
The high-angle measurements are calibration data. Only the tread share
of the empirical total enters the combined-shear limit. Additional
side resistance represents soil displacement. The slower mechanistic
branch mobilizes soil shear and side resistance continuously using the
same relative velocities. The 0.1 m/s contact-renewal regularization is
a study assumption. [Green, Table 2](https://ntrs.nasa.gov/api/citations/19750021903/downloads/19750021903.pdf#page=41)

The model also estimates a resisting axle moment from the pressure work
of compacting the footprint. The axle solve and native contact wrench
include this signed moment once. Native contact still supplies normal
reaction. Estimated sinkage is a quasi-steady force-law parameter;
the DEM does not deform or carry rut history.

The WES soil proxies are 0.98 MN/m³ penetration-resistance gradient,
760 Pa cohesion, 38.5° internal friction angle and 1,524 kg/m³ dry bulk
density. Using the penetration gradient for wheel pressure, scaling unit
weight by 1.62 m/s², and choosing 0.025 m as the shear-displacement scale
are study assumptions. [Ishigami et al.](https://doi.org/10.1002/rob.20187)

### Physical validation

Closing FMR-005 requires representative FLIP wheel tests at positive and
negative slip angles, multiple normal loads, and combined drive and cornering,
with the wheel construction, soil preparation, gravity and uncertainty recorded.
Vehicle trials must also supply pivot, release and rolling-turn yaw and lateral
velocity time histories. Establish the allowed prediction error for the intended
use before comparing held-out trials. Surface-test or flight telemetry with a
known initial state would support that comparison.

### Wheel-force model and acceptance tests

The native mobility suite exercises the force law used in the wheel spin solve
and the applied contact forces. At 277 N wheel load, it splits a prescribed
contact into one, two and four points with the same load centroid, surface
normal and slip. The total force and moment must agree within 1e-10 N and
1e-10 N·m, including when drive demand saturates the tread. Separate cases
cover unloading, zero lateral slip and both slip directions.

The load-transfer check refits the rolling curve while withholding one WES
load group, then predicts both observations in that group. Across the six
predictions the mean absolute error is 7.6 N and the largest relative error
is 17.3%. Intermediate angles, driven wheels, pivots and
FLIP hardware still need independent measurements.
[Green, Table 2](https://ntrs.nasa.gov/api/citations/19750021903/downloads/19750021903.pdf#page=41)

The steering fixture reads the mounted wheel calibration and collects the
native load, drive torque, longitudinal and lateral force, lateral slip speed,
slip angle, estimated sinkage and lateral dissipation for each wheel at 10 Hz.
The trace includes chassis yaw rate and velocity from the same observation.
FMR-002 checks support and contact response. FMR-003 and FMR-004 check chassis
motion under the manual controller. FMR-005 tracks validation against independent
measurements on hardware.
