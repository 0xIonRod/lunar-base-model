# Compact FLIP egress tracks

## Sources

Astrolab's [LEAG October 2025 FLIP Mission Overview](https://www.hou.usra.edu/meetings/leag2025/pdf/5034.pdf)
describes fabric-tether descent down Griffin's steep ramps; its Figure 1 shows
the compact tracks and Figure 2 hardware egress testing. Venturi's
[NASA workshop presentation, slide 25](https://www.nasa.gov/wp-content/uploads/2024/01/scalable-battery-pack-designed-for-lunar-terrain-vehicles-abw-2025.pdf)
shows the test vehicle on steep tracks with curved transitions. These sources
establish the architecture, not flight dimensions, stiffness, payout or strength.

## Installed component

`vehicles/griffin_1.usda` references `components/lander/griffin_flip_egress_visual.usda`.
SysML owns the study dimensions in `griffin_flip_egress.sysml`. Two 0.48 m-wide
tracks follow seven stations, with flat approaches, curved piecewise transitions
and steep lips. Their centres match FLIP's wheel tracks at ±1 m. The lip reaches
2.84 m outboard, beyond the 2.25 m bus half-width, at a local height of 0.63 m,
so FLIP transfers from the lip to the surface; the tracks are not a continuous
roadway to the ground.

The component's 180-degree installed yaw selects lander +X and keeps the mission
payload yaw and adapter frames. The render surface is a closed rectangular sweep
with authored normals: smooth across the bent profile, with hard sheet edges.
Twelve box proxies follow the two profiles (a whole-profile convex hull would fill
the undercut). They attach to the lander body, are invisible to rendering and keep
`PhysicsCollisionAPI` with collision enabled. There are no separate rigid ramp
bodies or folding actuators. The component defines its own structure and walking
materials.

Two fabric strips and deck anchor blocks show the tether rest routing near the
rear wheels. They are non-colliding render geometry; the tethered descent itself
is simulated by the controlled-egress task (see [FLIP controlled egress](flip-controlled-egress.md)).
The lander mass owner includes the fixed geometry; individual hardware masses
and structural qualification are open.

`tools/griffin_compact_egress.rhai` authors the component through the native
document owner with typed plans, per-track readback and explicit saves.

## Manual release

F and the DETACH ROVER HUD action release the physical adapter at the solver
boundary and keep automatic route guidance disabled. The production handoff
acquires rover control and releases the parking brake.

FLIP's four motors select the shared `DCMotor` `coast_at_zero` mode through USD,
from the SysML study choice: at exactly zero demand the open H-bridge carries
back-EMF with zero winding current, torque and heat. Deploy LunCoSim's
`assets/models/LunCo/Electrical/DCMotor.mo` with this Twin and restart the
simulator after deploying it.

## Checks

`tests/griffin_compact_egress.usda` checks measured landing, compact assembly
presence, adapter retention, twelve contact proxies and settled native topology:

```sh
luncosim test --scene twins/astrobotic-griffin-1/tests/griffin_compact_egress.usda --verdict-channel GRIFFIN_COMPACT_EGRESS --max-ticks 2500 --threads 0
```

`tests/griffin_compact_manual_release.usda` checks one release event, the joint
graph after release, no pending detach, a live dynamic rover, zero brake and
autopilot after the handoff, possession, no gearbox fault and forward travel
under one second of forward input. `tests/FlipIdleMotorContract.mo` checks coast,
short-circuit braking, powered drive and the three power balances of the motor.
