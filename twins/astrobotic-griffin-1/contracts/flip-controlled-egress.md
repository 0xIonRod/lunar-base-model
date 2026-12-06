# FLIP controlled egress study

## References and scope

Astrolab's [FLIP Mission Overview, LEAG 2025, Fig. 2](https://www.hou.usra.edu/meetings/leag2025/pdf/5034.pdf)
describes fabric tethers and shows the steep, near-vertical dismount. The
[Venturi NASA Battery Workshop presentation, slide 25](https://www.nasa.gov/wp-content/uploads/2024/01/scalable-battery-pack-designed-for-lunar-terrain-vehicles-abw-2025.pdf)
shows the curved tracks and rear-wheel straps. Astrolab's
[public egress-test description](https://www.linkedin.com/in/adrian-lujan-180b48108)
explicitly describes straps wrapped around the rear wheels. Its
[May 2026 mission release](https://www.astrolab.space/2026/05/18/astrolab-announces-nasa-payloads-for-upcoming-mission-to-the-moon/)
describes direct egress without a deployable ramp.

These sources establish the concept, not flight rigging dimensions, allowable
loads, strap properties, actuator design or an operating procedure. This Twin
is an engineering study. In particular, the powered payout/take-up actuators
are explicit study assumptions; no public source establishes that FLIP has
these winches. Fabric/soil deformation, attachment strength, snagging, finite
wrap capacity, line failure and winch inertia are not modeled. The rigid wheel
and track dimensions remain the existing reconstruction.

## Ownership and sequence

USD owns the bodies, adapter, native wheels, track geometry, source assets and
parameters. `requirements/griffin_flip_egress.sysml` records study settings.
Modelica owns tension-only elasticity/damping, frictionless routing over the
convex exit, independent ideal payout/take-up, finite load-command response,
speed/pitch governors, energy and reaction wrenches. Production uses a reduced
balanced bridle around each rear wheel: its resultant passes through the axle
and wheel spin creates no shaft work. This is an explicit assumption because
the public references do not disclose end attachments or strand tensions. The
single-strand cylindrical-wrap mode remains an isolated study option; applying
its upper-strand couple throughout the final rear drop assisted that drop.
The shared `scenarios/griffin_tether_egress.rhai` behavior-tree task
owns sequencing and evaluates measured safety gates. Its normal mode waits for
DEPLOY FLIP; the test fixture explicitly enables verification mode.

1. Wait for qualified landed state, establish parking hold and inspect both
   mounted spans with the restraint disabled.
2. Take up balanced preload and dwell before requesting adapter release. The
   mission authenticates the controller and rechecks live loads before detach.
3. Confirm solver retirement, settle braked, release both actors' brake holds,
   and retire manual possession/neutral input holds before program drive.
4. Descend straight along the rails. Refresh actual wheel/lander kinematics and
   apply Modelica wheel wrenches plus opposite lander reactions. Bound line
   loads, imbalance, speed, attitude, travel, progress and elapsed time. A low
   line load is acceptable while both rear tires have measured support; an
   unsupported rear axle must retain both loaded lines. Hold unloaded front
   wheel spin to avoid dumping its angular momentum into chassis pitch when
   braking. Qualify front traction at the loaded toe before terrain touchdown;
   that handoff does not authorize final drive unlock.
5. Require stable four-wheel terrain contact, upright attitude, low speed and
   angular rate, and clearance beyond the track toe. Brake, unload both lines,
   dwell and announce **DISCONNECT TETHERS**. Production remains parked with
   restraint enabled until that explicit command. It rechecks ground support,
   clearance, both loads (at most 5 N) and stored energy (at most 0.05 J), then
   disables restraint and clears/releases its native wrench holds. The test
   fixture automatically requests this last step after the same gates pass.
6. The mission authenticates the release event and independently rechecks live
   ground/clearance and unloaded/cut telemetry. Only then restore operator
   control and announce drive unlock. Verification additionally commands and
   checks a forward manual-drive proof, then parks.

The inclined egress intentionally pitches close to vertical; the final upright
criterion applies at ground transfer. A separate rail attitude gate limits
sideways departure and over-center pitch. The Modelica pitch governor acts
before that hard limit; it does not enlarge the acceptance envelope.

## Operation

`DEPLOY FLIP` lowers and parks FLIP; `DISCONNECT TETHERS` completes the operator
handoff. `griffin_surface_ops::disconnect_tethers()` is the scripting equivalent
of the HUD command. It rejects the request without cutting while the adapter is
attached, lines remain loaded, energy is stored or native ground transfer is
unstable. Selecting FLIP during automatic descent is an operator takeover and
stops the sequence safely. The tether slings are 64-point periodic curves
composed inside each wheel's render root.

Inspect shading with `--render-profile standard --render-quality balanced`; the
`fast` profile renders standard materials unlit while the custom hardware shaders
keep their own lighting.
