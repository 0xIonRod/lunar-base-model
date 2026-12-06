# Griffin and FLIP size basis

These are provisional reconstruction requirements, not an as-built mechanical
ICD. A successful geometry check proves implementation of the assumptions; it
does not prove the assumptions describe flight hardware. The SysML packages own
the current values (`griffin_visual_configuration.sysml`,
`griffin_bus_requirements.sysml`, `griffin_landing_legs_requirements.sysml`,
`griffin_propulsion_requirements.sysml`, `flip_cad_requirements.sysml`,
`flip_requirements.sysml`); this record gives their basis. Replace estimates when
configuration-specific evidence becomes available. Numerical precision in derived
coordinates is for interface closure, not measurement accuracy.

## Evidence and configuration boundaries

* [NASA MSS 2024 NDL presentation](https://ntrs.nasa.gov/citations/20240004236),
  slide 8 (PDF page 8), labels a Griffin/VIPER illustration **4.5 m across and
  2.0 m high**. Those arrows describe the Griffin/VIPER vehicle envelope, not a
  measured Griffin-1 bus. This is a scale anchor with a configuration mismatch.
* [Astrobotic June 2026 Griffin-1 hardware](https://www.astrobotic.com/griffin-1-lunar-lander-unveiled-ahead-of-environmental-testing/)
  shows the current structure, seven-engine configuration and side panels.
  The handling stand beneath it is ground equipment. The photograph has
  perspective and no calibrated scale; it supports proportions, not dimensions.
* [Astrolab LPSC 2026 abstract 1874](https://www.hou.usra.edu/meetings/lpsc2026/pdf/1874.pdf)
  identifies four wheels, skid steering and a 480 kg launch constraint inherited
  from the VIPER allocation. It publishes **no numerical body or wheel sizes**.
* `flip_cad_requirements.sysml` records the local reference-informed CAD study:
  body 1476 × 2116 × 396 mm, 2000 mm track, 1700 mm wheelbase, 450 mm tire-band
  radius and 280 mm tire width. **All are estimates**, not supplier data.

## Coordinate frames

Twin USD uses SI metres, Y up and a right-handed frame. The FLIP CAD uses X
lateral, Y longitudinal, Z up, mapped to USD as CAD (X,Y,Z) → USD (Y,Z,X); FLIP
travels along USD −Z, its wheel stations sit at X = ±1.0 m (half of the 2.0 m
track) and Z = ±0.85 m (half of the 1.7 m wheelbase), and wheel cylinders use
axle axes consistent with that mapping. Check saved composed geometry, not only
source tables, when accepting a change.

## Bus, deck and tanks

The June 2026 integration hardware is the shape and solar-panel baseline; the
gold finish is a presentation preference. The exterior bus span is an estimated
4.50 m, consistent with the Griffin/VIPER envelope above, with an internal frame
height of about 0.72 m (low confidence, roughly 0.60–0.84 m); the photographs do
not calibrate either. The primary airframe is an open eight-sided clipped square
with eight posts and upper and lower perimeter beams, and the octagonal top deck
takes its dimensions and centre datums from `GriffinVisualConfiguration`. The
payload walking top is at local Y 2.12 m above the 0.44 m touchdown reference,
below the solar array tops. Four tank proxies occupy cardinal stations and pass
through support-ring openings with clearance; no supplier tank dimensions are
public. The body, mounts, tank stations and support openings are dependent
packaging estimates that keep neighbouring parts aligned, not separately measured
dimensions. The body collision proxy is a set of boxes inscribed in the internal
octagonal envelope, a coarse structural proxy rather than exact bay geometry.

## Landing legs

Each leg is a bus-to-foot prismatic joint along the primary member's bus-to-hub
line, with the other translations and rotations locked. Barrel geometry belongs
to the bus mount and piston geometry to the moving leg. The three-member
appearance follows the [PGH hardware photograph](https://www.pghtech.org/UserFiles/Image/OnRAMP/Astrobotic/griffin.png),
which does not establish the flight linkage; secondary braces move with the foot
as an appearance approximation. The four leg stations and pad envelopes extend
beyond the octagonal body. Each moving leg carries a 180 kg proxy mass. The
spring and damper derive from the nominal axial quarter-load of the assembly
under lunar gravity and critical damping of the generalized quarter mass; the
50 mm compression, 20 mm rebound and 12 kN force cap are study assumptions.
Recalculate them when the mass budget changes.

## Main engines

Astrobotic's [product page](https://www.astrobotic.com/lunar-delivery/landers/griffin-lander/)
gives the seven-engine count; the 2022
[Payload User Guide, p.26](https://www.astrobotic.com/wp-content/uploads/2022/01/PUGLanders_011222.pdf)
gives a five-engine baseline with 700 lbf units. Applying that unit rating to
the seven current units is an explicit estimate, not a flight specification.
Astrobotic's [propulsion hot-fire report](https://www.linkedin.com/posts/astrobotic_the-astrobotic-team-recently-completed-a-activity-7402458294524530689-09jf)
confirms two fuel, two oxidizer and three helium pressurant tanks with
pressure-fed hypergolic propulsion, but no unit ratings, loads or chamber
geometry.

The shared `LunCo.Propulsion.BellNozzle` inverts the supersonic area–Mach
relation and obtains the exit/chamber pressure ratio from
[NASA Glenn's isentropic relations](https://www.grc.nasa.gov/WWW/BGH/isentrop.html).
Its authored c-star
and thrust coefficient supply the chamber's effective exhaust velocity;
pressure and thrust use the same gas and throat assumptions. The model assumes
choked, attached ideal-gas expansion. It does not solve equilibrium chemistry,
flow separation, injector geometry, finite helium inventory or discrete engine
pulsing. Fuel energy applies to fuel mass flow.

| Current study datum | Value | Source or explicit estimation rationale |
| --- | --- | --- |
| Unit / aggregate design thrust | 3,113.755 N / 21,796.286 N | Historical 700 lbf rating extrapolated to seven current units; applicability is unconfirmed |
| Chamber / supply reference | 1.5 MPa / 2.5–3 MPa | Retained pressure study; leaves at least 1 MPa for valve/injector loss |
| Gas gamma / c-star / efficiency | 1.2 / 1550 m/s / .96 | Reduced gas assumptions; not measured Griffin performance |
| Exit bore radius / bell length / visual wall | .334 m / .52 m / .006 m | Retained visual estimates; no nozzle drawing was found |
| Throat bore radius / aggregate bore area | .018077777339853586 m / .007186840039031625 m² | Solve F=Cf(epsilon) Pc At against the estimated unit rating, using the retained exit bore |
| Vacuum thrust coefficient | 2.0218701400894896 | Native nozzle result for the above geometry and gamma |
| Nominal aggregate / fuel / oxidizer flow | 7.244798426 / 2.012444007 / 5.232354419 kg/s | Pc At divided by c-star and efficiency, then split at the inherited O/F 2.6 |
| Ideal / efficiency-adjusted exhaust velocity | 3133.898717 / 3008.542768 m/s | Native Cf × c-star, then the single chamber efficiency factor |
| Actuator admission envelope | 39,111.056 N | ceil(nominal flow × sqrt(3 MPa / 1 MPa)) = 13 kg/s, multiplied by the same efficiency-adjusted velocity; not nominal thrust |
| Initial reactant inventories | 1000 kg each | Still inherited, unsourced integration loads; not accepted flight loading |

Each engine exposes an open hollow bell and an uncapped hollow chamber/throat
mesh. The skirt's nozzle-exit recess of 20 mm and its shell depth derive from the
nozzle envelope and adapter plane.

## A110 attitude thrusters

Agile confirms [A110 flight-unit delivery to Astrobotic in December 2023](https://agilespaceindustries.com/press/2023-year-in-review).
The [manufacturer's 2023 A110 datasheet](https://static1.squarespace.com/static/634ee7b32099c80fdfcc8cac/t/6418ea80e1144560207215ca/1679505951405/AgileSpace_A110SpecDoc.pdf)
is the reference configuration, not a current Griffin as-built ICD. Checked 5 October 2026. It identifies two direct-acting solenoid valves, refractory chamber
and nozzle, titanium inlet tubes and a stainless valve body. The drawing gives
a 2.4 inch exit diameter (60.96 mm) and 9 inch overall envelope. Griffin's
component uses that exit diameter, expansion ratio 70 and a derived 3.643 mm
throat radius. Bell height 84 mm and chamber length 85 mm are estimates from
157/430 and 160/430 of the drawing's 9 inch dimension. Valve/inlet cylinder
sizes, 45 degree separation, 0.5 mm visual wall and contour exponent 0.55 are
explicit visual estimates; mounting orientation remains a reconstruction.

The nominal operating point is 111.2 N, M20/MON3, O/F 0.90, 19.25 g/s fuel,
17.33 g/s oxidizer and 220 psia chamber pressure (1.5168466 MPa). The nominal
Isp used by the simulation is **derived** from thrust divided by total flow
and standard gravity: 309.9848083 s. The published Isp >=305.5 s is a minimum,
not a nominal value. These are A110 reference values, not measured Griffin
flight-unit performance. Commands represent averaged valve duty at 60 Hz;
the published sub-5 ms pulse capability and sub-10 ms transients require a
finer discrete valve model and are not reproduced by this duty approximation.


## Starvation test allowance

The reactant-exhaustion observers wait for actual reservoir depletion, then allow
one second for the public availability boundary and the 0.08 s valve response to
settle while commands stay held. A 10 s timeout bounds a failed command or feed;
the 5 kg fuel fixture needs about 5 / 2.01244 = 2.48 s at nominal flow plus
startup and settlement. The opposite feed must stay available, and native
combustion, RCS and plume outputs must reach exactly zero.
