# Griffin 8 — FreeCAD body and articulated rails

Open **[griffin_8_lander.FCStd](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_8_lander.FCStd)** (download) in FreeCAD. It carries the Griffin 7 rail geometry and all 12 hinge expressions. Use FreeCAD 1.1.1.

![Griffin 8, stowed](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_8_stowed.png)

## Get the CAD files

Git keeps the two models and the pictures in its history, not in the current tree. To put them in this folder, where the scripts look for them, run here:

```sh
git restore --source=7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd -- '*.FCStd' '*.png'
sha256sum -c SHA256SUMS
```

In a shallow clone, first run `git fetch --depth 1 origin 7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd`. Without Git, download [griffin_8_lander.FCStd](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_8_lander.FCStd) and the baseline [griffin_7_lander.FCStd](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_7_lander.FCStd). Git ignores the files in this folder. To publish a changed model, attach it to a release or another permanent address, and update these links and `SHA256SUMS`.

## What is included

- Editable native model with 40 new body features: perimeter frame, upper/lower adapter cones, underdeck webs, tank gussets and leg-root yokes.
- [Structural cutaway](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_8_frame_cutaway.png), [underside](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_8_body_bottom.png) and [deployed-ramp preview](https://raw.githubusercontent.com/0xIonRod/lunar-base-model/7e37d3854b896fec5fbeef9c7e81e9fd7cb65dcd/freecad/griffin_8/griffin_8_deployed.png).
- [Griffin 7 baseline](#get-the-cad-files) required by the incremental body builder, plus build, seating, audit and presentation scripts.
- [Reference notes and limitations](griffin_8_body_notes.md).

This is a reference-informed GLAM-like, five-engine study, not flight CAD; the Twin models the current seven-engine Griffin. Dimensions and mounting details are estimates. The open underside follows the referenced structural architecture. Internal systems and fasteners are not comprehensively modeled.

## Move the ramps

In the model tree, select **RampSettings** (label: ramp controls), then edit **ForeDeployment** or **AftDeployment** in the Data panel from 0 (stowed) to 100 (deployed). Alternatively, use FreeCAD's Python console:

```python
p = App.ActiveDocument.getObject('RampSettings')
p.ForeDeployment = 100
App.ActiveDocument.recompute()
Gui.activeDocument().activeView().fitAll()
```

Return the value to 0 to stow it. Rails and joints are native document geometry/expressions; opening the saved model does not require running a build script.

## Verification boundary

`validate_griffin_8_body.py` checks the added body features for validity, zero-gap attachment and added-body intersections above 1 cubic millimetre, statically and at 15 sampled ramp poses. These are geometric checks, not continuous collision detection or engineering qualification.

## Rebuild or audit

Run these commands with FreeCAD's executable directory on PATH, from this folder:

```powershell
FreeCADCmd.exe build_griffin_8_body.py
FreeCADCmd.exe seat_griffin_8_body.py
FreeCAD.exe present_griffin_8.FCMacro
```

The seating script also runs `validate_griffin_8_body.py`. To audit without rebuilding, run `FreeCADCmd.exe validate_griffin_8_body.py`; it writes its audit report and leaves the model unchanged. The presentation macro styles, saves and reopens **this package's** Griffin 8 file, and produces previews. Use a backup before rebuilding; the scripts replace their generated Griffin 8 outputs.

Scripts default to their own folder, not a particular user's home directory. Optionally set `GRIFFIN8_WORK_DIR` to a separate working directory containing `griffin_7_lander.FCStd` and `validate_griffin_8_body.py`. Outputs then go there. If executing a script manually through FreeCAD's console, supply its absolute path as `__file__` in the execution namespace.

The Twin does not import this file: it is CAD reference geometry, and the Twin's USD owns the simulated lander.
