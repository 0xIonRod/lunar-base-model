# Griffin interactive performance acceptance

The target is **60 FPS at 1280 × 720, High quality, with real-time physics on
the reference laptop**. This is an interactive simulator
target, independent of flight-model calibration and component conformance.

Use the production executable, standard PBR materials, authored shadows and
terrain, the standard fixed timestep and substeps, and time rate 1×. Keep
the complete Griffin/FLIP mission model. Changing to unlit materials, reducing
terrain quality, disabling physical systems or dropping simulation steps does
not qualify the target.

Measure a 24-second settled window of the mission. Enter that window only after the mission's
authored verdict, ready admission, resolved connections and completed terrain
streaming. Record the active camera and physical viewport dimensions before
and after the window, with a rendered capture of the actual scene. An Editor
component preview has a different workload and cannot qualify the mission.

Report frames delivered per monotonic wall second from `EnginePerformance`
sample counters, completed simulation seconds per wall second from the shared
clock, frame-time distribution, pending simulation demand, and runtime/render
diagnostics. The frame-rate target applies to the window average. Report clock
endpoint quantization and API timing uncertainty alongside throughput; do not
hide a sustained simulation deficit behind the FPS result. Rendering that has
stopped or a faulted/held simulation invalidates the window.

Use a task-owned `LUNCOSIM_CONFIG` directory to prevent workspace restoration
from installing old documents or window geometry. Set
`LUNCOSIM_EPHEMERAL_SETTINGS=1` as well. Verify the actual viewport through
`SceneCameraAudit`; a requested window size does not prove the resulting
render resolution. Record executable and source hashes, GPU/driver, quality,
camera, terrain residency, and concurrent CPU/GPU work. A contention-affected
sample is diagnostic evidence, not clean acceptance.

Status: open. No qualifying windowed mission performance window has been
measured; component passes and Editor captures do not establish this target.
