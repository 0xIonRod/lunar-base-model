// A ballistic engine-off drop lands faster than the crash speed: the engine
// arrests the assembly at contact and pauses it as a structural crash.
const TEST_KIND = "headless";
const LANDER = "/Griffin1SurfaceOps/Lander";
fn simulation_dependencies(me, ctx) {
    let members = [find_path(LANDER), find_path(LANDER + "/GNC"),
        find_path(LANDER + "/MainPropulsion"), find_path(LANDER + "/ContactValidity")];
    #{modelica_entities: members, entity_reads: members,
      entity_writes: [find_path(LANDER), find_path(LANDER + "/GNC")],
      query_reads: ["QueryPhysicsState", "ReadPorts", "GetReadiness", "AnalyzeSysml", "ReadActiveTwinContract"],
      required_inputs: [#{owner: "sysml.twin-analysis", identity: twin_source_identity()}]}
}
fn on_start(me, ctx) {
    this.lander = find_path(LANDER); this.gnc = find_path(LANDER + "/GNC");
    this.model = find_path(LANDER + "/ContactValidity");
    this.propulsion = find_path(LANDER + "/MainPropulsion");
    this.start_tick = sim_tick(); this.held_at = (); this.done = false;
    this.maximum_thrust = 0.0; this.peak_descent = 0.0; this.bounded = true;
    this.crashes = 0; this.crash_explained = false; this.warnings = 0; this.explained = false; this.released = false;
    subscribe("physics.crash"); subscribe("simulation-object-paused");
    let control = griffin_controls::control_lander();
    let input = cmd("SimulateIntent", #{target: this.lander, intent: "forward", held: true});
    if control.ok != true || input.ok != true { throw("Engine-off input was not admitted"); }
}
fn on_event(me, evt, ctx) {
    if evt.name == "physics.crash" {
        this.crashes += 1;
        this.crash_explained = evt.severity == "Warning"
            && evt.value.contains("beyond the scene's impact speed of 10.0 m/s")
            && evt.value.contains("of motion dissipated across");
        emit("GRIFFIN_ENGINE_OFF_IMPACT_EVENT_EVIDENCE", evt);
    }
    // The crashed contact may be any member of the coupled assembly.
    if evt.name == "simulation-object-paused" && evt.value.contains("structural-crash") {
        this.warnings += 1;
        this.explained = evt.severity == "Warning" && evt.value.contains("coupled simulation paused");
    }
}
fn on_tick(me, ctx) {
    if this.done { return; }
    if !this.released && get(this.lander, "piloted") >= 0.5 {
        let released = cmd("SimulateIntent", #{target: this.lander, intent: "forward", held: false});
        if released.ok != true { throw("Engine-off pitch input could not be released"); }
        this.released = true;
    }
    let state = query("QueryPhysicsState", #{id: this.lander});
    this.maximum_thrust = max(this.maximum_thrust, griffin_spec::main_engine_total(this.propulsion, "thrust_n"));
    this.peak_descent = max(this.peak_descent, -state.linear_velocity_mps[1]);
    this.bounded = this.bounded && vlen(state.linear_velocity_mps) < 1000.0
        && vlen(world_pos(this.lander)) < 100000.0;
    if state.simulation_object_paused && this.held_at == () {
        this.held_at = sim_tick(); this.pose = world_pos(this.lander);
        this.model_time = get(this.model, "ModelicaModel.current_time");
        this.controller_time = get(this.lander, "ModelicaModel.current_time");
        this.gnc_time = get(this.gnc, "ModelicaModel.current_time");
    }
    if this.held_at == () && sim_tick() - this.start_tick < 1800 { return; }
    if this.held_at != () && sim_tick() - this.held_at < 30 { return; }
    this.done = true;
    let ready = query("GetReadiness", #{});
    let limit = get(this.model, "speed_limit_mps");
    report_verdict([
        t_true(this.released && this.maximum_thrust == 0.0, "the ballistic drop keeps its engines extinguished"),
        t_true(this.peak_descent > limit && limit > 0.0, "the drop reaches the authored model-validity boundary"),
        t_true(this.crashes == 1 && this.crash_explained && this.held_at != (),
            "one crash names the impact speed, the crash speed and the dissipated energy"),
        t_true(state.rigid_body_disabled && state.simulation_object_pause_reason.condition == "structural-crash",
            "native integration stops with the crash condition"),
        t_true(this.warnings == 1 && this.explained, "one warning explains the complete coupled pause"),
        t_true(this.held_at != () && world_pos(this.lander) == this.pose
            && get(this.model, "ModelicaModel.current_time") == this.model_time
            && get(this.lander, "ModelicaModel.current_time") == this.controller_time
            && get(this.gnc, "ModelicaModel.current_time") == this.gnc_time,
            "pose, guidance, controller and validity clocks remain stopped"),
        t_true(this.bounded && ready.ready && !ready.world_hold && !ready.faulted,
            "containment preserves finite state and a usable scene")
    ], "Griffin engine-off impact", "GRIFFIN_ENGINE_OFF_IMPACT");
    emit("GRIFFIN_ENGINE_OFF_IMPACT_EVIDENCE", #{peak_descent_mps: this.peak_descent,
        maximum_thrust_n: this.maximum_thrust, speed_limit_mps: limit,
        condition: state.simulation_object_pause_reason});
}
