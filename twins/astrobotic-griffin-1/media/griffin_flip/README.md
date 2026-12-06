# Griffin and FLIP film layers

Film-only scenes reference the canonical Griffin/FLIP Twin and shared simulator
assets; no vehicle geometry is copied here. The layers are authored through
LunCoSim USD document operations. The marketing package owns the story, shot
timing, narration and take selection. The normal Twin startup scene remains
`scenes/griffin_1_surface_ops.usda`.

## Layout

- `scenes/` holds the film scenes. Several extend a base layer of the same name in
  `scenes/base/`.
- `scenarios/` holds `capture.rhai`, the `headful_*_capture.rhai` capture
  controls and the `*_policy_validated_profile.rhai` operations for the drive,
  solar and route takes.
- `environments/south_pole_surrogate.usda` is the film-tuned NOBILE03 terrain.
- `ui/` holds the runtime HUD surfaces; `ui/runtime_surfaces.json` is the
  manifest the marketing stage tool installs.

## Takes

`routes.usda`, `plans.usda` and `later.usda` compose one shared destination,
(-8, -1.8668532820884138, -22) metres; the route policy rejects unequal
endpoints. Both rovers reach it with independent physical copies, face their solar
cells toward the native Sun, move clear by the same authored distance and brake.
All motion, turns and waiting are physical and contribute to the energy result.
Validation requires measured arrival, small parked drift, valid contact and energy
accounting, not a preferred winner. The route result hides the scene's `film-map`
HUD through `SetRuntimeHudVisibility` and restores it after recording.

`drive.usda` adds a wide slope-analysis camera with the same exposure as its
physical camera. The capture program enables the native terrain diagnostic only
for the slope take; its lead-in can run at 5x, and the climb switches to 1x and
records two native fixed ticks per image.

The landing comparison uses `drop-low-refresh.usda` and `drop-high-refresh.usda`:
one- and two-metre engine-off releases.

## Capture

Capture uses native fixed simulation steps: two 60 Hz ticks per 30 fps image, or
ten for the route comparison, whose speed is labelled in the film. The lunar-day
ground and body-fixed orbital camera use the native celestial clock. Loading a
recording scene starts a take, and capture prims are disarmed after each take, so
do not load one casually or overwrite an accepted destination. Drive, solar,
routes and moon-day receive an explicit `ctx.output_path`.

These are educational mission-model examples, not flight-qualified Griffin/FLIP
predictions.
