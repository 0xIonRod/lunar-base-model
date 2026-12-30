# CAD sources

- **Griffin lander:** [griffin_8](griffin_8/README.md) is the editable FreeCAD
  body and articulated-rail study. Its builder starts from the
  `griffin_7_lander.FCStd` baseline. The CAD files are not in the current tree;
  its README has the download links and the command that restores them.
- **FLIP rover:** the CAD body layer the Twin uses lives in
  [`twins/astrobotic-griffin-1/components/rover/flip/`](../twins/astrobotic-griffin-1/components/rover/flip/README.md).
  The wheel layers are downloads, listed in the Twin's
  [`Assets.toml`](../twins/astrobotic-griffin-1/Assets.toml).
  Their geometry is specified by
  [FlipCadRequirements](../twins/astrobotic-griffin-1/requirements/flip_cad_requirements.sysml)
  and summarised in [FLIP requirements](../requirements/flip-rover.md).

Both are reference-informed study geometry, not flight or as-built CAD.
