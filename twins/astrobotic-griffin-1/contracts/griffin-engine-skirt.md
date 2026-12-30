# Griffin engine skirt

The skirt is a public-reference reconstruction around the seven-engine cluster.
The [June 2026 hardware photograph](https://www.nasa.gov/image-detail/26-06-15-griffin-1-pressconference-1348-edit/)
provides configuration context, not calibrated skirt dimensions. The large black
support visible in that photograph is ground equipment. It is not part of the
flight skirt in this model.

`GriffinEngineSkirtComponent` in `griffin_propulsion_requirements.sysml` owns
the rail, tapered shell, adapter, apron and exhaust-opening dimensions. The
3.44 m rail span, 60 mm lower inset, 1.44 m aperture apothem and 20 mm nozzle
exit recess remain packaging assumptions. Engine sizing assumptions and their
limits are recorded in `requirements/griffin_propulsion_requirements.sysml`.

The outer shell and inner liner have finite radial stock and real upper and
lower lips. Their 8 mm visual allowance derives from the existing apron
allowance. It is not a measured flight blanket gauge, structural thickness,
thermal conductivity or heat-protection qualification. The liner stock lies
outside the exhaust aperture; the apron meets the shell's inner wall. The
engine stations and outside skirt envelope are preserved.

The apron uses its separate satin-gray finish. The outer shell uses the shared
silver MLI material. The recessed liner uses the shared silver metal material. All three surfaces
are single sided, with consistently outward-facing closed material volumes
around an open central exhaust path. Their display meshes do not add mass or
collision ownership.

Figure D of the [NASA/JPL environmental-test gallery](https://science.nasa.gov/photojournal/voyager-technologies-griffin-1-completes-environmental-testing-at-nasa-jpl/)
shows diagonally folded silver panels, material returning below the rim and
small amber sealing patches. The [Voyager acceptance-test video](https://www.linkedin.com/posts/voyg-acceleratingtheadvantage-missionready-ugcPost-7527007400839774208-Ottj/)
at 57.5 seconds supplies a second low-angle view of the wrapped bay. The
[Astrobotic assembly photo](https://x.com/astrobotic/status/1981715211871469731/photo/1)
shows the exposed hardware and its cleanroom support fixture.

Eight side covers follow the mounted shell's taper. Eight apron covers turn
under the rim and leave a strip of the inner lip visible. Offset folds vary
across the panels and six amber patches follow individual foil facets. The
side covers seat immediately below the rail. The 72 mm side and 28 mm apron
relief controls, 2 mm cover thickness and finish values in
`griffin_voyager_revision.sysml` are appearance estimates. The propulsion
assembly's rail, shell, apron and opening provide the fitting datums.

GES-002 requires measured finite wall geometry. The production propulsion
observer reads the composed mesh vertices, face indices and render-side
setting. It measures edge incidence, opposing edge direction, positive signed
volume, minimum and maximum shell/liner stock at both lips and apron thickness.
Both measured stock bounds must match the declared allowance within the
source-owned geometry tolerance. GES-004 separately
checks bell clearance and the exhaust path; GES-006 checks the rail and shell
against their source-owned profile. These observations share the same source
revision and USD document/stage generation, across bounded script callbacks.

The predicate checks both thickness extrema: collapsed-lip and fourfold-thick
lower-lip fixtures must each fail exactly `GES-002-finite-walls`.
The portable driver is `tests/check_skirt_failure_rejection.py`; it forks,
edits, saves and reads back each disposable fixture through the document API,
then removes it. Each trial uses a new scratch identity so restored documents
cannot claim its path.

The side covers hang between the corner seams and turn under the lip. Both skins
meet at the fold, with zero positional residual across the saved seam
vertices. The closest cover remains 26.4 mm outside its aperture edge plane.
Eight shallow facings sit against the recessed adapter. Their innermost
edges clear the projected bell envelopes by at least 36 mm. The photos show
the outside foil. The facings inside the engine bay are a visual reconstruction.

The reusable plans are `skirt_style_plan`, `skirt_plan`, `skirt_apron_plan`
and `adapter_panel_plan` in `griffin_voyager_detail.rhai`.
[Native underside and RCS views](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/twins/astrobotic-griffin-1/docs/images/griffin-underside-and-rcs.jpg)
