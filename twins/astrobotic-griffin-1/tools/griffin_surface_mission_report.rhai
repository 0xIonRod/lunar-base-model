// Griffin surface mission evidence and verdict construction.
//
// Receives the mission's live state explicitly. The scenario remains the sole
// owner of that state and calls these functions only at phase/report gates.

const MISSION_ROOT = "/Griffin1SurfaceOps";
const ROVER = MISSION_ROOT + "/FLIP";
const DOCK = MISSION_ROOT + "/FLIPPayloadAdapterJoint";

fn trace_event(state, evt) {
    if state.event_trace == () || state.event_trace.len() >= 64 { return state.event_trace; }
    let source_id = if evt.source == () { () } else { evt.source };
    let source_path = ();
    if source_id != () { source_path = usd_path(source_id); }
    state.event_trace.push(#{
        name: evt.name,
        source: source_id,
        source_path: if source_path == () { "" } else { source_path },
        sim_tick: evt.sim_tick,
    });
    state.event_trace
}




fn fail_phase(state, phase) {
    if state.phase_failure_reported == true { return true; }
    print("[griffin] phase failure: " + phase);
    // Keep a typed, bounded snapshot beside the phase failure. This is a
    // read-only query: a failure must never turn into a hidden pose mutation.
    let gates = griffin_surface_ops::landing_gate_report();
    let landing = #{
        position: gates.position,
        leg_contact_geometry: gates.leg_contact_geometry,
        all_legs_contact: gates.all_legs_contact,
        upright_axis_y: gates.upright_axis_y,
        ground_speed: gates.ground_speed,
        descent_speed: gates.descent_speed,
        angular_speed: gates.angular_speed,
        landing_contact: gates.landing_contact,
        touchdown: gates.touchdown,
        engine_cutoff_contact: gates.engine_cutoff_contact,
        landing_handoff: gates.landing_handoff
    };
    // Preserve the facts needed to diagnose this phase, rather than repeat
    // complete geometry/provider snapshots and the whole historical trace.
    // Each failed result is streamed independently from the summary below.
    // Only these identities are needed here. A full-Twin projection can
    // exceed the Rhai bridge budget before the failure event is delivered.
    let source = sysml_requirements::source_with_selection([], [
        "GriffinFunctionalRequirements::gr004", "GriffinSimulationAccuracyRequirements::gr039"],
        ["Griffin1Requirements::Verify_GriffinSurfaceOperations"]);
    let failure = #{id: "GR-004-phase-" + phase, component: "mission",
        requirement: "GriffinFunctionalRequirements::gr004",
        verification: "Griffin1Requirements::Verify_GriffinSurfaceOperations",
        kind: "phase", path: global::MISSION_ROOT,
        actual: #{phase: phase, sim_tick: sim_tick()},
        expected: "completed", ok: false, error: "mission phase or preflight failed"};
    let mass_evidence = state.guidance_assembly_mass_evidence;
    let mass_ok = mass_evidence != () && mass_evidence.ok == true;
    let mass_check = #{id: "GR-039-guidance-assembly-mass", component: "guidance",
        requirement: "GriffinSimulationAccuracyRequirements::gr039",
        verification: "Griffin1Requirements::Verify_GriffinSurfaceOperations",
        kind: "preflight", path: global::MISSION_ROOT + "/Lander/GNC", actual: mass_evidence,
        expected: "guidance input equals the complete current dynamic joint-island mass in kilograms",
        ok: mass_ok, error: "complete solver mass, guidance input, units, or validity evidence is missing or mismatched"};
    let results = [failure, mass_check];
    let failures = [failure];
    if !mass_ok { failures.push(mass_check); }
    report_structured_verdict(#{ok: false, verification:
        "Griffin1Requirements::Verify_GriffinSurfaceOperations",
        requirement_count: results.len(), check_count: results.len(),
        pass_count: results.len() - failures.len(), failure_count: failures.len(),
        non_pass_count: failures.len(), source_revision: source.source_revision,
        source_files: source.source_files, result_chunks: [results], failures: failures,
        metrics: #{phase: phase, event_trace: state.event_trace,
            clocks: clock_snapshot(), landing_gates: landing}},
        "GRIFFIN SURFACE OPS", "GRIFFIN_SURFACE_OPS");
    emit("griffin_phase_timeout", #{phase:phase});
    true
}



