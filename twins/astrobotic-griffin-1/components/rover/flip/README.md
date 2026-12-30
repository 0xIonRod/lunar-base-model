# FLIP component bundle

The FLIP vehicle is `../../../vehicles/flip.usda`, used by the visual,
surface-operations and CAD driving scenes. This directory holds its CAD layers
and Modelica sources; it is a component bundle, not a separately registered Twin.

- `FLIP_visual_Body.usda` and `FLIP_visual_FL|FR|RL|RR.usdc`: the CAD visual
  layers, referenced unchanged by the vehicle. The four wheel layers are
  downloads: `../../../Assets.toml` holds their addresses, and LunCoSim serves
  them at this path from `.cache/`. Git does not keep them.
- `models/FlipManualSteering.mo`, `models/FlipPanelController.mo`: manual
  differential steering and the solar-panel hinge controller.
- `flip_metal_imager.usda`: the mounted METAL imager payload.

Presentation material bindings, raised chassis rails, hatch surrounds and solar
frame caps are authored at the vehicle level over the unchanged CAD layers. They
are artistic rendering studies owned by `GriffinPresentationStudy::SocialFinish`,
not engineering material properties.

The vehicle composes the catalogue skid rover with a physical wheel drivetrain,
suspension sliders, motor/gearbox/shaft network and panel hinge/controller. It
selects finite battery power and carries its own thermal network with explicit
motor, gearbox, bearing, brake, tire and contact boundaries and a 250 K radiator
sink. A photovoltaic component is mounted on the moving panel body, with its own
environment probe and a connection to the battery bus. Electrical components add
no mechanical mass over the CAD budget. Battery energy (6.22 kWh) and the rounded
solar peak (270 W) match Astrolab's public power post; the 28 V bus, panel
area/efficiency and conversion behavior are study assumptions.

Mount: the rover root is 0.70 m above Griffin's 2.119999885559082 m deck datum,
at the mission's 172.483-degree lander/rover heading. The payload fixed joint is
the release interface; its rover anchor is `(0, -0.7, 0)`.

The read-only mount gate runs through `RunRhai`: evaluate
`scenarios/tests/griffin_flip_mount.rhai` and call
`verify(doc_id, "/Griffin1SurfaceOps")` on the open mission document. Its eight
checks cover seating, adapter endpoints and vertical alignment, the panel hinge
and the four wheel and drive stations.
