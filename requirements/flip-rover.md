# FLIP rover requirements

**Status: study model.** The Twin's `vehicles/flip.usda` is the FLIP rover: a
reference-informed CAD study with simulator dynamics, not flight-qualified or
as-built vehicle data. Requirements and their verification live in SysML:
[FlipCadRequirements](../twins/astrobotic-griffin-1/requirements/flip_cad_requirements.sysml)
holds the CAD geometry, `FlipRequirements::FlipRover` the runtime vehicle facts
and `FlipMotionRequirements` the driving and panel acceptance. The
[motion contract](../twins/astrobotic-griffin-1/contracts/flip-motion-runtime.md)
owns the panel drive gains and their units.

## Sources and authority
- S1: [Astrolab LPSC 2026 project update](https://www.hou.usra.edu/meetings/lpsc2026/pdf/1874.pdf):
  four wheels, skid steer, and a 480 kg launch-mass constraint.
- S2: [Astrolab official rendering](https://www.astrolab.space/wp-content/uploads/2025/06/Picture1-1.jpg):
  deployed panel along one side. This is visual orientation evidence, not an engineering drawing.
- S3: [Astrolab FLIP](https://www.astrolab.space/flip-rover/):
  flexible wheels and battery-enclosure context.
- S4: [Astrolab Griffin-1 announcement](https://www.astrolab.space/2025/02/05/astrolabs-flip-rover-joins-astrobotics-griffin-1-to-the-moon/):
  public 30 kg payload capacity.
- S5: [Astrolab mission announcement](https://www.astrolab.space/2026/05/18/astrolab-announces-nasa-payloads-for-upcoming-mission-to-the-moon/):
  direct top-deck egress. Ramp use is a separate study scenario, not a required flight sequence.
- D1: CAD study geometry carried by the Twin's CAD layers; detailed dimensions are estimated study values.
- L1: simulator assumptions of the Twin's USD and Modelica models.

## Geometry (D1)
Coordinates: right-handed, millimetres, X lateral, Y longitudinal, front = -Y,
Z up. Ground datum Z = 0. These are geometric study definitions, not manufacturer tolerances.

| Parameter | Value | Meaning / provenance |
|---|---:|---|
| Wheel count | 4 | Source fact S1; CAD LF, LR, RF, RR |
| Steering architecture | skid steer | Source S1; no steer-yaw joint in this CAD |
| Wheel main-band radius / diameter | 450 / 900 mm | D1 estimate, excluding raised ribs |
| Wheel maximum rib radius / diameter | 458 / 916 mm | D1 estimate, nominal rotational envelope |
| Wheel tire width | 280 mm | D1 axial width; caps/bolts excluded |
| Wheel center height | 458 mm | D1; rib-tip nominal ground envelope |
| Wheelbase | 1700 mm | D1 front-to-rear center distance |
| Track | 2000 mm | D1 left-to-right center distance |
| Wheel centers | X = ±1000, Y = ±850, Z = 458 mm | D1 four combinations; front negative Y |
| Wheel controls | LeftWheelRoll, RightWheelRoll (degrees) | D1; same value applied to both wheels on a side around +X; no imposed vehicle translation |
| Baseplate plan / thickness | 1460 × 2100 / 20 mm | D1 X × Y; Z 360 to 380 |
| Skinned body envelope | 1476 × 2116 × 396 mm | D1 X × Y × Z; Z 360 to 756; excludes wheels, panel, payload and lander mounts |
| Wheel-band overall lateral span | 2280 mm | D1; full vehicle max span also includes caps/bolts |
| Panel backing nominal plan / thickness | 1800 × 1380 / 20 mm | D1 along hinge × folding span; before hinge relief cuts |
| Panel frame outer plan, closed | 1840 × 1420 mm | D1 along hinge × folding span; excludes sensors |
| Panel nominal backing area | 2.484 m² | Derived gross rectangle; not active cell area or power rating |
| Hinge origin | (-690, 0, 950) mm | D1 world coordinates |
| Hinge axis | global Y, longitudinal | S2 orientation; location D1 estimate |
| Panel angle control | SolarAngle = 0…90 degrees | D1; saved 0, example deployment 82; not flight limits |
| Rotation convention | Rz(+90°) Rx(-clamp(SolarAngle,0,90)) | Native parent/local composition; positive control raises panel from deck, equivalent negative global-Y rotation |
| Free-edge center | (690,0,950) mm at 0° | D1 hinge-frame point (0,-1380,0) |
| Free-edge at 82° | approximately (-497.94,0,2316.57) mm | Derived pose, excluding frame and sensors |

The effective geometry angle is clamped to 0-90 degrees by the native expression,
even if scripted assignments retain an out-of-range value in SolarAngle.
The panel moves as one assembly; fixed bearings/pins and deck rests remain fixed.
The moving knuckles rotate about the pins. The panel closes over the deck, rises
along the rover side, and returns to the same closed pose. The sensor bar and both
camera groups move with the panel. In the Twin the panel is a separate rigid body on the named revolute `PanelHinge`.

## Mass, payload, power and unknown performance
| Parameter | Value / status | Scope and evidence |
|---|---|---|
| Available launch-mass constraint | 480 kg | S1 mission constraint; not a measured rover mass |
| Actual rover launch / dry / loaded mass | TBD | Requires supplier data |
| Payload capacity | 30 kg | S4 public value; the current ICD and allocation are unconfirmed |
| Runtime dynamic assembly | 450 kg: 343 kg body, four 18 kg wheels, four 5 kg carriers, 15 kg panel | L1 study assumption; does not demonstrate 480 kg compliance |
| Runtime battery | 28 V, 222.14 Ah (6.22 kWh), initial SOC 85% | L1 assumed voltage and charge |
| Runtime solar input | capped at 270 W | L1 power proxy; not measured power |
| Panel hinge drive | 20 N·m/degree, 3.5 N·m·s/degree, 60 N·m cap, −90…0 degree travel | L1 simulator tuning, not supplier actuator data |
| Max speed, grade, suspension travel, tire stiffness | TBD | Supplier or test data required |
| Charging, thermal limits, panel deployment speed/torque | TBD | Supplier data required |
| Adapter dimensions, release hardware and latch | TBD | Requires the rover/lander ICD |
