# Griffin 8 — body

Griffin 8 is the Griffin 7 rail model with 40 structural body features:
upper/lower octagonal perimeter beams, eight corner posts, upper payload-support
and lower launch-adapter cones with flanges, four underdeck webs, sixteen
tank-cradle gussets, and four bored landing-leg root yokes.

## Reference and modeling boundary

[Astrobotic Payload User's Guide, August 2021](https://science.nasa.gov/wp-content/uploads/2023/11/astrobotic-lunar-landers-pug.pdf), printed pages 25–26, shows the frame, upper support cone, lower launch-vehicle adapter cone, tank bays and propulsion arrangement. These inform the body architecture. The open underside is intentional; this is not a sealed box with an omitted bottom panel.

This is a GLAM-like, five-engine study, not an exact reconstruction of current Griffin flight hardware. Dimensions, mounting details and interfaces are estimates fitted to the model, not manufacturer engineering drawings. Avionics, wiring, plumbing, complete thermal blankets and fasteners are not comprehensively modeled.

## Checks

`validate_griffin_8_body.py` verifies that:

- the Griffin 7 shape definitions, global placements and 12 hinge expressions are unchanged;
- all 40 body features have valid geometry;
- no body feature intersects existing volumetric features or another body feature by more than 1 cubic millimetre;
- the 69 named attachments (cone flanges, perimeter posts, deck webs, tank gussets and both plates of each leg-root yoke) have zero gap to six decimal places;
- no body/ramp overlap exceeds 1 cubic millimetre at 15 sampled deployment positions from 0 to 100 percent.

This is sampled geometric testing, not continuous collision detection, load validation, flight qualification or terrain testing.

## Files

The [README](README.md#get-the-cad-files) says how to get the `.FCStd` and `.png` files.

- `griffin_8_lander.FCStd`: the model.
- `griffin_7_lander.FCStd`: the rail baseline the builder starts from.
- `build_griffin_8_body.py`: constructs the body features from Griffin 7.
- `seat_griffin_8_body.py`: trims the new frame interfaces and runs `validate_griffin_8_body.py`.
- `present_griffin_8.FCMacro`: creates view metadata, styles the geometry, renders inspection views and reopens the saved file twice.
- `griffin_8_frame_cutaway.png`: an inspection view with skins, tanks and carrier hidden; the saved assembly keeps them.
