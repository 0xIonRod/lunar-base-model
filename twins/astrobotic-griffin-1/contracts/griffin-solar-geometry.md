# Griffin solar geometry acceptance

The mounted model is a reconstruction of the three faceted arrays in the
June 2026 hardware reference. The source catalog retains the Astrobotic/NASA
photographs and the source-owned reconstruction datums. Metric dimensions,
attachment stock and clearances remain study assumptions. This acceptance
does not establish a flight installation drawing, deployment mechanism or
structural qualification.

The active `Verify_GriffinSolarRequirements` objective contains ten requirements:

| Requirement | Acceptance evidence |
| --- | --- |
| GSA-001 | Typed declared count, unique source identities and active composed array roots agree with the canonical lander count. |
| GSA-002 | Every source-declared member and installed cell-row mesh is active and has visibility other than invisible. |
| GSA-003 | Composed centres and collecting normals face the forward and signed forward chamfers; no opposite array is installed. Geometric and dimensionless tolerances retain their separate source values. |
| GSA-004 | Every requirement selected by the resolved verification coverage graph has an unambiguous typed source-catalog link. |
| GSA-005 | Installed dimensions, stations and orientations match the source-defined reconstruction. |
| GSA-006 | Frame, cell surface and backplane mesh envelopes match their source datums. |
| GSA-007 | Installed cell rows retain the common metric pitch rather than squeezing cells to fit narrower faces. |
| GSA-008 | Hinge axis/dimensions/station and both support-link axial endpoints match their source-derived stations, including seating overlap. |
| GSA-009 | Rail, bracket, link and frame bounds preserve the required visible seating overlap. |
| GSA-012 | Adjacent frame corners meet within the source closure tolerance. |

Acceptance predicates are declared in SysML. Rhai reads composed USD facts,
derives measurements and executes the named required constraint memberships.
Missing pose or mesh data remain unavailable observations. GSA-008 accepts the
fixed presentation geometry. Endpoint measurement includes
the authored link rotation, scale, Cube size and translation, so a correctly
sized link cannot pass while pointing away from its mounting stations.

Transit Sun pointing is not part of this geometry objective; its required
mission envelope, exceptions and time-aligned attitude/power data are open in
`implementation_gaps.md`. The separate GSA-011 descent Sun-pointing requirement
and mapped runtime case are retained.

The negative check is a disposable document fork, authored through the live USD
API, that zeroes the forward negative-X link rotation while keeping its
dimensions and centre. The observer must reject it with exactly one failed check,
`GSA-008-SolarPanelForwardNegativeX-link-endpoints`, on the source's 2 mm endpoint
tolerance; fixture-admission, lint and timeout outcomes do not count.

