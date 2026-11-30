// Griffin-1 landing + surface-operations scenario.
//
// Powered descent and rover steering remain in their Modelica domains. This
// compact FLIP mission lands and retains its adapter until an explicit manual
// release. Older folding-ramp fixtures keep their historical mission branch.

const LANDER = "/Griffin1SurfaceOps/Lander";
const ROVER = "/Griffin1SurfaceOps/FLIP";
const DOCK = "/Griffin1SurfaceOps/FLIPPayloadAdapterJoint";

// Routine status cards can be hidden for a clean presentation. Faults retain
// their own notifications and every mission transition stays in telemetry.
fn mission_notice(text, kind) {
    if get_twin_setting("ui.mission_notifications") != false {
        notify_kind(text, kind);
    }
}

fn simulation_dependencies(me, ctx) {
    let lander = find_path(LANDER);
    let gnc = find_path(LANDER + "/GNC");
    let propulsion = find_path(LANDER + "/MainPropulsion");
    let altimeter_model = find_path(LANDER + "/Altimeter/Model");
    let imu = find_path(LANDER + "/IMU");
    let attitude_reference = find_path(LANDER + "/AttitudeReference");
    let attitude_propulsion = find_path(LANDER + "/AttitudePropulsion");
    let attitude_actuation = find_path(LANDER + "/AttitudeActuation");
    let rover = find_path(ROVER);
    let lander_environment = find_path(LANDER + "/Environment");
    let altimeter = find_path(LANDER + "/Altimeter");
    // Bootstrap identities are literal until the required SysML analysis is ready.
    let ramp_joints=if griffin_compact_egress::enabled() {[]} else {[
        find_path(LANDER+"/RampHingePort"),
        find_path(LANDER+"/RampHingePortTrackStarboard"),
        find_path(LANDER+"/RampHingeStarboard"),
        find_path(LANDER+"/RampHingeStarboardTrackStarboard"),
        find_path(LANDER+"/RampSectionHingePort01"),
        find_path(LANDER+"/RampSectionHingePort12"),
        find_path(LANDER+"/RampSectionHingePort01TrackStarboard"),
        find_path(LANDER+"/RampSectionHingePort12TrackStarboard"),
        find_path(LANDER+"/RampSectionHingeStarboard01"),
        find_path(LANDER+"/RampSectionHingeStarboard12"),
        find_path(LANDER+"/RampSectionHingeStarboard01TrackStarboard"),
        find_path(LANDER+"/RampSectionHingeStarboard12TrackStarboard"),
    ]};
    let entity_reads = [find_path("/Griffin1SurfaceOps"), lander, gnc, propulsion, altimeter_model, imu,
        attitude_reference, attitude_propulsion, attitude_actuation, rover,
        lander_environment, altimeter];
    let entity_writes = [rover, gnc];
    // The tracking-camera program is presentation-only and is not guaranteed
    // to project as a live simulation entity in headless scene tests. Mission
    // behavior never reads it, so it must not block the mission dependency plan.
    let modelica_entities = [lander, gnc, propulsion, altimeter_model, imu,
        attitude_reference, attitude_propulsion, attitude_actuation, rover];
    if griffin_compact_egress::enabled() {
        entity_reads.push(find_path(LANDER+"/CompactEgress"));
        entity_reads.push(find_path(LANDER+"/CompactEgress/RouteEntryAnnotation"));
        let tether=find_path("/Griffin1SurfaceOps/EgressTether");
        if tether>=0 {
            entity_reads.push(tether);entity_writes.push(tether);modelica_entities.push(tether);
        }
    }
    for name in ["EgressRampPort","EgressRampPortTrackStarboard","EgressRampStarboard","EgressRampStarboardTrackStarboard"] {
        if griffin_compact_egress::enabled() {continue;}
        for suffix in ["","/MiddleSection","/MiddleSection/ToeSection"] {
            entity_reads.push(find_path(LANDER+"/"+name+suffix));
        }
    }
    if !griffin_compact_egress::enabled() {
        for name in ["TransitionPlatePort","TransitionPlateStarboard"] {entity_reads.push(find_path(LANDER+"/"+name));}
    }
    for station in ["FL", "FR", "RL", "RR"] {
        entity_reads.push(find_path(ROVER+"/Suspension_"+station+"/Wheel_"+station));
    }
    for joint in ramp_joints {
        entity_reads.push(joint);
        entity_writes.push(joint);
    }
    #{
        modelica_entities: modelica_entities,
        entity_reads: entity_reads,
        entity_writes: entity_writes,
        query_reads: ["AnalyzeSysml", "ValidateSysml", "ReadActiveTwinContract",
            "QueryUsdPrim", "QueryUsdPrims", "QueryPhysicsState", "PhysicsPerformance",
            "ReadPorts", "ReadPortsBatch", "ReadModelicaStepSamples",
            "ListOpenDocuments", "Raycast", "TerrainHeight"],
        required_inputs: [#{owner: "sysml.twin-analysis", identity: twin_source_identity()}]
    }
}

fn on_start(me, ctx) {
    // Sourced identities are available after the required analysis is ready.
    this.ramp_latched_drive_profiles=[];
    if !griffin_compact_egress::enabled() {
    for binding in griffin_spec::ramp_flight_latch_bindings() {
        let latch = find_path(LANDER + "/" + binding.latch);
        track_entity_read(latch);
        track_entity_write(latch);
    }
    let held=griffin_surface_ramp_ops::hold_flight_latch_motors(LANDER);
    if held.ok!=true {throw("flight latch motor admission failed: "+held);}
    this.ramp_latched_drive_profiles=held.drives;
    }
    // This mission only reacts to these discrete control/phase edges. Opt into
    // the event filter so unrelated wheel/terrain collision chatter does not
    // enter the Rhai VM; the shared task/mission identity buffer remains
    // bounded and deterministic.
    // Scope vehicle events to their emitter. The source-scoped subscriptions
    // keep the mission's lander/rover semantics while preventing unrelated
    // controller traffic from entering this VM. The release edge is the
    // controller-owned event; continuous SetPorts commands are not mission
    // events and stay out of this hook entirely.
    let lander_gid = find_path(LANDER);
    let rover_gid = find_path(ROVER);
    if lander_gid >= 0 {
        subscribe_from("intent.edge", lander_gid);
        subscribe_from("lander_touchdown", lander_gid);
    }
    if rover_gid >= 0 {subscribe_from("intent.edge", rover_gid);}
    let egress_observer=find_path("/Griffin1SurfaceOps/CompactEgressObservation");
    if griffin_compact_egress::enabled() && egress_observer>=0 {
        subscribe_from("griffin_flip_egress_restraint_released", egress_observer);
        subscribe_from("griffin_flip_tether_motion_requested", egress_observer);
        subscribe_from("griffin_flip_tether_adapter_release_requested", egress_observer);
        subscribe_from("griffin_flip_tethers_ready_to_disconnect", egress_observer);
        subscribe_from("griffin_flip_tethers_requalifying", egress_observer);
    }
    let route_host = find_path("/Griffin1SurfaceOps/FlipRoute");
    if route_host < 0 { throw("FLIP operator route host is unavailable"); }
    subscribe_from("route_started", route_host);
    subscribe_from("route_stopped", route_host);
    subscribe("griffin_ramp_unfold_requested");
    subscribe("griffin_rover_release_requested");
    subscribe("griffin_tethers_disconnect_requested");
    subscribe("griffin_gnc_engagement_requested");
    for event_name in griffin_surface_ramp_ops::unfold_event_contract().ordered {
        subscribe(event_name);
    }
    subscribe("key:KeyU");
    for event_name in [
        "griffin_ramp_approach_reached", "griffin_ramp_exit_reached", "griffin_waypoint_1_reached",
        "griffin_waypoint_2_reached", "griffin_base_site_reached",
        "griffin_surface_route_stalled", "griffin_surface_route_control_failed",
    ] {
        subscribe(event_name);
    }
    this.lander_settled = false;
    this.touchdown_announced = false;
    this.release_requested = false;
    this.rover_detached = false;
    this.ramps_deployed = false;
    this.ramp_unfold_requested = false;
    this.route_engaged = false;
    this.route_interrupted = false;
    this.ramp_approach_reached = false;
    this.ramp_exit_reached = false;
    this.waypoint_1_reached = false;
    this.waypoint_2_reached = false;
    this.base_site_reached = false;
    this.surface_route_frame = ();
    this.mission_ready = true;
    this.phase_timeout = false;
    this.ramp_timeout = false;
    this.rover_brake_held = false;
    this.rover_egress_ready = false;
    this.rover_egress_block_notice = false;
    this.route_started = false;
    this.route_control_error = false;
    this.route_command_updates = 0;
    this.route_failure_evidence = ();
    this.route_preflight = ();
    this.egress_terrain_evidence = ();
    this.landing_setup_evidence = ();
    this.guidance_assembly_mass_evidence = ();
    this.rover_settle_probe_tick = ();
    this.ramp_settle_probe_tick = ();
    this.ramp_sections_expected = ();
    this.ramp_section_motion = ();
    this.ramp_root_motion = ();
    this.ramp_root_clearance_expected = ();
    this.ramp_root_clearance_evidence = ();
    this.ramp_section_final_commanded = false;
    this.ramp_unfold_waypoint_evidence = [];
    this.ramp_deployment_expected = ();
    this.ramp_traversal_stable_since = ();
    this.ramp_contact_geometry = ();
    this.ramp_deployment_mode = ();
    this.ramp_middle_settle_evidence = ();
    this.ramp_toe_settle_evidence = ();
    this.ramp_section_settle_evidence = ();
    this.ramp_deployment_settle_evidence = ();
    this.ramp_motion_trace = [];
    this.ramp_motion_trace_last_tick = ();
    this.phase_failure_reported = false;
    this.event_trace = [];
}

fn on_event(me, evt, ctx) {
    if evt.name=="griffin_tethers_disconnect_requested" {
        let status=griffin_controls::compact_tether_disconnect_status();
        if status.ok==true {emit("griffin_flip_tether_disconnect_granted");}
        else {griffin_controls::show_hint("Tethers retained: "+status.reason+".");}
        return;
    }
    if (evt.name=="griffin_flip_tethers_ready_to_disconnect" || evt.name=="griffin_flip_tethers_requalifying")
        && evt.source==find_path("/Griffin1SurfaceOps/CompactEgressObservation") {
        griffin_controls::show_hint(if evt.name=="griffin_flip_tethers_ready_to_disconnect" {
            "FLIP parked. Both tethers are unloaded. Click DISCONNECT TETHERS to enable manual drive."
        } else {"FLIP is settling. Tethers and parking brakes remain engaged."});
        griffin_controls::set_surface_action_buttons();
        return;
    }
    if griffin_compact_egress::enabled() && evt.name=="griffin_ramp_unfold_requested" {
        griffin_controls::show_hint("Compact tracks are fixed; use DETACH ROVER for manual release.");
        return;
    }
    if !griffin_compact_egress::enabled() {
    let motors=griffin_surface_ramp_ops::restore_released_motors(
        this.ramp_latched_drive_profiles,evt.name);
    if motors.ok!=true {throw("released flight latch motor restoration failed: "+motors);}
    }
    this.event_trace = griffin_surface_mission_report::trace_event(this, evt);
    let lander = find_path(LANDER);
    let rover = find_path(ROVER);

    if evt.name=="griffin_flip_tether_adapter_release_requested" {
        if evt.source!=find_path("/Griffin1SurfaceOps/CompactEgressObservation")
            || this.release_requested || find_path(DOCK)<0 {return;}
        let landed=griffin_surface_ops::landed_status();
        if landed.landed!=true {return;}
        let loads=[];
        for port in read_ports(find_path("/Griffin1SurfaceOps/EgressTether"),["tension0","tension1"]).ports {
            if port.direction=="out" && port.value!=() && port.value.is_finite() {loads.push(port.value);}
        }
        if loads.len()!=2 {return;}
        for load in loads {
            if load<griffin_tether_study::datum("minimumPretensionN")
                || load>griffin_tether_study::datum("maximumPretensionN") {return;}
        }
        if release_rover(this,false) {
            this.release_requested=true;griffin_controls::show_rover_release_pending();
        }
        return;
    }

    if griffin_compact_egress::enabled() && evt.name=="griffin_flip_tether_motion_requested" {
        let observer=find_path("/Griffin1SurfaceOps/CompactEgressObservation");
        let tether=find_path("/Griffin1SurfaceOps/EgressTether");
        if evt.source!=observer || !this.rover_detached || find_path(DOCK)>=0 || tether<0 {return;}
        let loads=[];
        for port in read_ports(tether,["tension0","tension1"]).ports {
            if port.direction=="out" && port.value!=() && port.value.is_finite() {loads.push(port.value);}
        }
        if loads.len()!=2 {return;}
        for load in loads {
            if load<griffin_tether_study::datum("minimumPretensionN")
                || load>griffin_tether_study::datum("maximumMissionTensionN") {return;}
        }
        // Semantic intent releases are actor scoped. The mission must retire
        // its own adapter-release brake hold; the observer cannot do so.
        let brake=griffin_controls::release_rover_brake();
        if brake==() || brake.ok!=true {throw("Mission brake handoff was rejected: "+brake);}
        // The manual-release task selected FLIP for the operator. Retire
        // that session before the deployment program takes over; otherwise
        // its neutral stick samples overwrite program throttle every tick.
        if is_controlled(rover) {
            let released=griffin_controls::release_rover();
            if released==() || released.ok!=true {throw("Manual-to-egress control handoff was rejected");}
        }
        this.rover_brake_held=false;
        emit("griffin_flip_tether_motion_granted");
        return;
    }

    if griffin_compact_egress::enabled()
        && evt.name=="griffin_flip_egress_restraint_released" {
        let observer=find_path("/Griffin1SurfaceOps/CompactEgressObservation");
        let restraint=griffin_controls::compact_tether_release_status();
        let transfer=griffin_controls::compact_rover_transfer_status();
        if evt.source!=observer || !this.rover_detached || find_path(DOCK)>=0
            || restraint.ok!=true || transfer.ok!=true {
            emit("griffin_flip_egress_blocked",#{reason:"restraint release event lacked live unloaded-tether or stable-ground evidence",
              restraint:restraint,transfer:transfer});
            return;
        }
        let brake=griffin_controls::release_rover_brake();
        if brake==() || brake.ok!=true {
            emit("griffin_flip_egress_blocked",#{reason:"parking brake release was rejected after tether transfer",command:brake});
            return;
        }
        let control=griffin_controls::control_rover();
        if control==() || control.ok!=true {throw("Qualified FLIP operator handoff was rejected");}
        this.rover_egress_ready=true;
        this.rover_brake_held=false;
        this.rover_egress_block_notice=false;
        let message="FLIP tethered egress complete: both lines are unloaded and cut, all four wheels are stable, and drive is enabled.";
        griffin_controls::show_hint(message);
        mission_notice(message,"success");
        emit("griffin_flip_egress_unlocked",#{restraint:restraint,transfer:transfer});
        griffin_controls::set_surface_action_buttons();
        return;
    }

    // The generic route follower can command FLIP without a keyboard edge.
    // Stop it immediately in the compact scene while no physical restraint is
    // installed; brake remains the final motion authority.
    if griffin_compact_egress::enabled() && evt.name=="route_started"
        && evt.source==find_path("/Griffin1SurfaceOps/FlipRoute") && this.rover_detached
        && !this.rover_egress_ready {
        // Route-program `inputs:enabled` is authored USD state, not a typed
        // runtime port. Neutralize the rover's native controller instead.
        let neutral=cmd("SetPorts",#{target:rover,writes:[["program_active",0.0],["autopilot_enable",0.0],["throttle",0.0],["steer",0.0]]});
        if neutral==() || neutral.ok!=true {throw("Unsafe FLIP route could not be neutralized");}
        let held=griffin_controls::hold_rover_brake();
        if held==() || held.ok!=true {throw("Unsafe FLIP route could not be stopped by the parking brake");}
        this.rover_brake_held=true;
        if !this.rover_egress_block_notice {
            let message="SAFE EGRESS LOCK: operator routes wait for ground transfer and tether release.";
            griffin_controls::show_hint(message);
            notify_kind(message,"warning");
            emit("griffin_flip_egress_blocked",#{reason:"compact egress route blocked without physical descent restraint"});
            this.rover_egress_block_notice=true;
        }
        return;
    }

    if evt.name == "griffin_gnc_engagement_requested" {
        let request = evt.value;
        if request == () || (request.enabled != true && request.enabled != false) {
            throw("Griffin GNC request requires an explicit enabled state");
        }
        let result = cmd("SetPorts", #{target: find_path(LANDER + "/GNC"),
            writes: [["engage", if request.enabled {1.0} else {0.0}]]});
        if result == () || result.ok != true {
            notify_kind("Griffin guidance engagement was rejected.", "error");
            throw("Griffin guidance engagement was rejected");
        }
        griffin_controls::guidance_engagement_applied(request.enabled);
        return;
    }

    if this.route_engaged && (evt.name == "route_started" || evt.name == "route_stopped")
        && evt.source == find_path("/Griffin1SurfaceOps/FlipRoute") {
        // The operator program already owns its start/stop writes. Retire the
        // mission branch without clearing the new program's guidance inputs.
        this.route_interrupted = true;
        this.route_engaged = false;
        emit("griffin_surface_route_interrupted", #{rover: rover, program_event: evt.name});
        print("[griffin] surface route yielded to operator program=" + evt.name);
        return;
    }

    // Selection can happen through the native viewport as well as our helper.
    // Explain a mechanically blocked drive attempt on that same input edge.
    if evt.name=="intent.edge" && evt.source==rover && griffin_controls::rover_attached() {
        griffin_controls::show_mounted_rover_controls();
    }

    // Adapter release does not grant manual drive. Retain the mission's
    // parking hold until the authenticated restraint-release handoff passes
    // the live ground, clearance and native wrench checks.
    if griffin_compact_egress::enabled() && evt.name=="intent.edge"
        && evt.source==rover && this.rover_detached && !this.rover_egress_ready {
        let value=evt.value;
        if value!=() && (value["intent"]=="forward" || value["intent"]=="backward")
            && (value["edge"]=="pressed" || value["edge"]=="pulse") {
            let held=griffin_controls::hold_rover_brake();
            if held==() || held.ok!=true {throw("Unsafe FLIP drive edge could not be stopped by the parking brake");}
            if !this.rover_egress_block_notice {
                let message="SAFE EGRESS LOCK: manual drive waits for stable ground transfer and tether release.";
                griffin_controls::show_hint(message);
                notify_kind(message,"warning");
                emit("griffin_flip_egress_blocked",#{reason:"ground transfer and restraint release have not passed"});
                this.rover_egress_block_notice=true;
            }
        } else if value!=() && (value["intent"]=="forward" || value["intent"]=="backward")
            && value["edge"]=="released" {
            this.rover_egress_block_notice=false;
        }
    }

    if evt.name=="intent.edge" && evt.source==rover && this.route_engaged {
        let value=evt.value;
        if value!=() && value["target_gid"]!=()
            && value["target_gid"].to_string()==rover.to_string() && is_controlled(rover)
            && (value["edge"]=="pressed" || value["edge"]=="pulse") {
            // Yield only the mission's guidance inputs. The controller owns
            // the pressed intent and its matching release edge.
            this.route_interrupted=true;
            this.route_engaged=false;
            let released=cmd("SetPorts",#{target:rover,writes:[
                ["program_active",0.0],["autopilot_enable",0.0]]});
            if released==() || released.ok!=true {
                this.route_control_error=true;
                notify_kind("FLIP mission guidance release was rejected.","error");
                throw("FLIP mission guidance release was rejected");
            }
            emit("griffin_surface_route_interrupted",#{rover:rover,intent:value["intent"]});
            print("[griffin] surface route yielded to operator intent="+value["intent"]);
        }
        return;
    }

    // Shared controller and HUD requests converge on the same Twin-owned
    // manual actions. F on FLIP retains its vehicle-specific control meaning.
    if evt.name == "intent.edge" && evt.source == lander {
        let value = evt.value;
        griffin_controls::set_surface_action_buttons();
        if value != () && value["intent"] == "action" &&
           (value["edge"] == "pressed" || value["edge"] == "pulse") {
            let result=griffin_surface_ops::request_rover_release();
            if result.ok != true {notify_kind(result.error,"warn");}
        }
        return;
    }

    // The native shortcuts are accepted while the lander is the active local
    // vehicle. The HUD uses the same request functions without a possession
    // requirement; neither route is restricted by landing or mission phase.
    if evt.name == "key:KeyU" && owner_of(lander) == 0 && owner_of(rover) != 0 {
        let result = griffin_surface_ops::request_ramp_unfold();
        if result.ok != true { notify_kind(result.error, "warn"); }
        return;
    }

    if evt.name == "griffin_ramp_unfold_requested" {
        if this.ramp_unfold_requested || this.ramps_deployed { return; }
        this.ramp_unfold_requested = true;
        griffin_controls::show_ramp_unfolding_actions();
        print("[griffin] manual ramp unfold accepted");
        return;
    }

    if evt.name == "griffin_rover_release_requested" {
        if this.release_requested {
            if !this.rover_detached {griffin_controls::show_rover_release_pending();}
            return;
        }
        if griffin_compact_egress::enabled() {
            if griffin_controls::compact_tether_installed() {
                emit("griffin_flip_tether_egress_requested");
                griffin_controls::show_hint("Preparing FLIP tethers. Adapter release waits for balanced pretension.");
                return;
            }
            // Submit the explicit click in the event hook, including while
            // transport is paused. The task only observes solver retirement.
            if release_rover(this,false) {
                this.release_requested=true;
                griffin_controls::show_rover_release_pending();
            }
            return;
        }
        if release_rover(this, false) {
            this.release_requested = true;
            griffin_controls::show_rover_release_pending();
        } else {
            this.phase_timeout = true;
            this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "adapter-release");
        }
        return;
    }

    if evt.name == "lander_touchdown" && evt.source == lander {
        let status = update_landing_status(this.lander_settled, this.touchdown_announced);
        if status.ok == true { this.lander_settled = status.landed; this.touchdown_announced = status.touchdown_announced; }
        return;
    }
    // The route task emits these edges from its horizontal arrival predicate.
    // Markers only present the frozen landed route; they do not qualify arrival.
    if evt.name == "griffin_ramp_approach_reached" {
        this.ramp_approach_reached = true;
        return;
    }
    if evt.name == "griffin_ramp_exit_reached" {
        this.ramp_exit_reached = true;
        this.egress_terrain_evidence = griffin_surface_ops::egress_terrain_runtime_evidence(rover);
        emit("griffin_ramp_exit_reached_confirmed");
        return;
    }
    if evt.name == "griffin_waypoint_1_reached" {
        this.waypoint_1_reached = true;
        emit("griffin_waypoint_1_reached_confirmed");
        return;
    }
    if evt.name == "griffin_waypoint_2_reached" {
        this.waypoint_2_reached = true;
        emit("griffin_waypoint_2_reached_confirmed");
        return;
    }
    if evt.name == "griffin_base_site_reached" {
        this.base_site_reached = true;
        emit("griffin_surface_ops_complete");
        print("[griffin] base site reached; surface operations complete");
        return;
    }
    // Route helpers emit their structured verdict at the observation point.
    // A failed task leaf may finish before this nested event hook runs, so
    // this hook is intentionally trace-only for route failure events.
}

fn landing_setup_preflight() {
    let setup = griffin_requirements::landing_setup_geometry_check(
        (), "/Griffin1SurfaceOps/LandingTarget",
        "/Griffin1SurfaceOps/Lander");
    if setup.ok != true {
        let detail = setup.error;
        print("[griffin] landing geometry preflight evidence: " + setup);
        if detail == () || detail == "" {
            detail = "landing geometry check failed without a diagnostic";
        }
        print("[griffin] landing geometry preflight failed: " + detail);
        notify_kind("Griffin landing target or DEM datum does not match the SysML geometry.", "error");
        emit("griffin_surface_ops_geometry_failed");
        return setup;
    }
    print("[griffin] landing geometry and four-leg spring rest-pose preflight PASS (target Y="
        + setup.landing_target.actual_y + " m, DEM Y=" + setup.landing_surface.measured_surface_y + " m)");
    setup
}

fn begin_descent(state) {
    let status = griffin_surface_ops::landed_status();
    if status.ok != true {
        notify_kind("Landing state is unavailable; powered descent is inhibited.", "error");
        emit("griffin_surface_ops_guidance_arm_failed");
        return false;
    }
    // A landed mission stays disarmed. During flight, arming belongs to the
    // validated mission; the airframe's piloted mux decides which commands
    // reach propulsion, including when possession precedes this preflight.
    if status.landed {
        griffin_controls::show_briefing();
        return true;
    }
    let mass = state.guidance_assembly_mass_evidence;
    if mass == () || mass.ok != true {
        let detail = if mass == () || mass.error == () { "assembly mass evidence is unavailable" } else { mass.error };
        print("[griffin] guidance mass preflight failed: " + detail + " " + mass);
        notify_kind("Guidance has no valid complete lander assembly mass; powered descent is inhibited.", "error");
        emit("griffin_surface_ops_guidance_mass_failed");
        return false;
    }
    print("[griffin] guidance dynamic joint-island mass preflight PASS: " + mass);
    let arm = griffin_surface_ops::arm_descent_guidance();
    if arm.ok != true {
        let detail = if arm.error == () { "descent guidance could not be armed" } else { arm.error };
        print("[griffin] descent guidance arm failed: " + detail);
        notify_kind("Descent guidance did not accept mission authority.", "error");
        emit("griffin_surface_ops_guidance_arm_failed");
        return false;
    }
    // Start on the follow camera unless the operator already possesses Griffin.
    if owner_of(find_path(LANDER)) == () { griffin_surface_ops::follow_lander(); }
    griffin_controls::show_briefing();
    emit("griffin_powered_descent_started");
    mission_notice("Griffin-1 powered descent started.", "info");
    print("[griffin] powered descent started");
    true
}

fn update_landing_status(previously_landed, already_announced) {
    let status = griffin_surface_ops::landed_status();
    status.touchdown_announced = already_announced;
    if status.ok == true {
        // Contact qualification may flicker while suspension settles. Announce
        // once for this scene descent; keep reporting the actual live status.
        if status.landed && !already_announced {
            touchdown_notice();
            status.touchdown_announced = true;
        }
        if !status.landed && previously_landed {
            if griffin_compact_egress::enabled() {griffin_controls::show_hint(if griffin_controls::compact_tether_installed() {"FLIP deployment waits for confirmed landing."}else{"LANDING NOT CONFIRMED: manual DETACH ROVER remains available."});}
            else {griffin_controls::show_hint( "LANDING NOT CONFIRMED: U opens ramps; F detaches FLIP. Both remain available.");}
        } else if status.landed && !previously_landed && already_announced {
            // Restore the live contact notice after suspension settling without
            // announcing touchdown again or resetting the egress action phase.
        if griffin_compact_egress::enabled() {griffin_controls::show_touchdown_actions();}
            else {griffin_controls::show_hint( "FOUR-PAD CONTACT RESTORED: U opens ramps; F detaches FLIP.");}
        }
    }
    status
}

fn on_stop(me, ctx) {
    if this.route_engaged {
        let result=modelica_waypoint_stop(find_path(ROVER));
        if result==() || result.ok!=true {notify_kind("FLIP mission stop was rejected.","error");}
        this.route_engaged=false;
    }
    // Retire this mission's shared scene card when its scenario stops.
    griffin_controls::show_hint( "");
    objectives_hud("griffin-controls", []);
    griffin_controls::clear_surface_operation_actions();
}

fn touchdown_notice() {
    griffin_controls::show_touchdown_actions();
    emit("griffin_touchdown_confirmed");
    mission_notice("Griffin-1 touchdown confirmed.", "success");
    print("[griffin] touchdown confirmed");
}

fn release_rover(state, already_requested) {
    if already_requested { return true; }

    let joint = find_path(DOCK);
    if joint == () || joint < 0 {
        // The adapter is already absent. Keep the same completion gate as a
        // requested detach so the mission never treats a command acknowledgement
        // as proof of topology removal.
        return true;
    }

    // Establish the parking hold before removing the adapter, so solver
    // retirement cannot leave FLIP free to roll during the handoff.
    let rover = find_path(ROVER);
    let writes=[["throttle",0.0],["steer",0.0]];
    writes.push(["brake",1.0]);
    if griffin_compact_egress::enabled() {
        writes.push(["program_active",0.0]);
        writes.push(["autopilot_enable",0.0]);
    }
    let brake = cmd("SetPorts", #{target: rover,writes:writes});
    if brake == () || brake.ok != true {
        notify_kind("FLIP release brake was rejected.", "error");
        return false;
    }
    if griffin_compact_egress::enabled() {
        let held=griffin_controls::hold_rover_brake();
        if held==() || held.ok!=true {
            notify_kind("FLIP release parking hold was rejected.", "error");
            return false;
        }
    }

    // This is an execution-time release request. The generic physics bridge
    // retires the live edge at its solver boundary; this Twin waits for the
    // entity to disappear before announcing completion or driving the rover.
    let release = cmd("DetachJoint", #{
        target: joint,
        intent: "Interactive"
    });
    if release==() || release.ok!=true {
        notify_kind("FLIP adapter release was rejected.", "error");
        return false;
    }
    print("[griffin] FLIP adapter detach requested; waiting for solver retirement");
    true
}

fn adapter_detach_complete() {
    let joint = find_path(DOCK);
    joint == () || joint < 0
}

fn complete_rover_release(me) {
    griffin_controls::show_rover_controls();
    emit("griffin_flip_released");
    let message=if griffin_compact_egress::enabled() {
        "FLIP adapter detached; the brake stays on until tethered descent, four-wheel contact, and unloaded line release pass."
    } else {"FLIP payload adapter detached; manual rover control is available."};
    mission_notice(message, "info");
    print("[griffin] FLIP payload adapter detached");
}

fn engage_rover(me) {
    emit("griffin_flip_deployed");
    // Re-claim the released rover with the shared typed possession command.
    // The route task below writes normal SetPorts through nav_command; there is
    // no bespoke EngageAutopilot command or hidden teleport path.
    let route_ack = griffin_surface_ops::engage_route_subject();
    if route_ack.ok != true {
        notify_kind("Authored FLIP route was rejected: " + route_ack.error, "error");
        emit("griffin_phase_timeout");
        return #{ok: false, error: route_ack.error};
    }
    let steering = griffin_controls::configure_route_steering();
    if steering == () || steering.ok != true {
        let detail = if steering == () { "route steering configuration returned no result" } else { steering.error };
        notify_kind("FLIP route steering was rejected: " + detail, "error");
        emit("griffin_phase_timeout");
        return #{ok: false, error: detail};
    }
    // The adapter release makes FLIP a live rigid body.  Take explicit
    // ownership of the settle phase through the shared controller surface:
    // stop any authored/autopilot writer and hold the normal brake intent
    // until the authoritative pose/velocity gate passes.  No pose or velocity
    // is overwritten here.
    let brake = griffin_controls::hold_rover_brake();
    if brake == () || brake.ok != true {
        let detail = if brake == () { "controller rejected settle brake" } else { brake.error };
        notify_kind("FLIP settle brake was rejected: " + detail, "error");
        emit("griffin_phase_timeout");
        return #{ok: false, error: detail};
    }
    mission_notice("FLIP deployment complete; authored rover route continues.", "success");
    print("[griffin] FLIP authored route continues after release");
    #{ok: true}
}

fn release_rover_settle_brake() {
    let brake = griffin_controls::release_rover_brake();
    if brake == () || brake.ok != true {
        let detail = if brake == () { "controller rejected brake release" } else { brake.error };
        notify_kind("FLIP route brake release was rejected: " + detail, "error");
        return #{ok: false, error: detail};
    }
    print("[griffin] FLIP settle brake released; route authority is active");
    #{ok: true}
}

fn ramp_unfold_task() {
    seq([
        // Manual requests start this independent physical sequence immediately;
        // unattended runs request it only after their landing gates complete.
        wait_until(|m| this.ramp_unfold_requested || this.ramp_timeout),
        check(|m| this.ramp_timeout != true),
        once(|m| {
            let clear=griffin_surface_ramp_ops::clear_roots();
            if clear.ok!=true{
                this.ramp_timeout=true;
                this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-root-clearance-command");
            }else{this.ramp_root_motion=clear.motion;this.ramp_root_clearance_expected=clear.expected_angles;}
            true
        }),
        check(|m| this.ramp_timeout != true),
        par_race([
            seq([wait_until(|m| {
                let tick=sim_tick();let previous=this.ramp_settle_probe_tick;
                if previous!=() && tick>=previous && tick-previous<6{return false;}
                this.ramp_settle_probe_tick=tick;
                let progress=griffin_surface_ramp_ops::root_motion_progress(this.ramp_root_motion);
                if progress.ok!=true{
                    this.ramp_timeout=true;
                    this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-root-clearance-progress");
                    return true;
                }
                this.ramp_root_motion=progress.motion;
                if !progress.complete{return false;}
                let evidence=griffin_surface_ops::physical_ramp_hinges_settled(this.ramp_root_clearance_expected,
                    griffin_spec::physical_ramp_hinge_settle_angle_tolerance_rad());
                this.ramp_root_clearance_evidence=evidence;
                evidence.ok==true && evidence.settled==true
            })]),
            seq([wait(20.0),once(|m|{
                this.ramp_timeout=true;
                this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-root-clearance-settle");true
            })])
        ]),
        check(|m| this.ramp_timeout != true),
        once(|m|{emit(griffin_surface_ramp_ops::unfold_event_contract().root_clear_settled);true}),
        once(|m| {
            this.ramp_motion_trace = [];
            this.ramp_motion_trace_last_tick = ();
            this.ramp_section_final_commanded = false;
            let middle = griffin_surface_ramp_ops::unfold_middle_sections();
            if middle.ok != true {
                this.ramp_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-middle-unfold-command");
            } else {
                this.ramp_sections_expected = middle.expected_angles;
                this.ramp_section_motion = middle.motion;
            }
            true
        }),
        check(|m| this.ramp_timeout != true),
        par_race([
            seq([
                wait_until(|m| {
                    let trace = griffin_surface_ops::update_physical_ramp_motion_trace(
                        this.ramp_motion_trace, this.ramp_motion_trace_last_tick,
                        "middle-unfold");
                    this.ramp_motion_trace = trace.samples;
                    this.ramp_motion_trace_last_tick = trace.last_tick;
                    let tick = sim_tick();
                    let previous = this.ramp_settle_probe_tick;
                    if previous != () && tick >= previous && tick - previous < 6 {
                        return false;
                    }
                    this.ramp_settle_probe_tick = tick;
                    let progress=griffin_surface_ramp_ops::section_unfold_progress(
                        this.ramp_sections_expected,"middle",this.ramp_section_final_commanded,
                        this.ramp_unfold_waypoint_evidence,this.ramp_section_motion);
                    if progress.ok!=true {
                        this.ramp_timeout=true;
                        this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-middle-unfold-progress");
                        return true;
                    }
                    this.ramp_section_settle_evidence=progress.evidence;
                    this.ramp_sections_expected=progress.expected_angles;
                    this.ramp_section_final_commanded=progress.final_commanded;
                    this.ramp_section_motion=progress.motion;
                    this.ramp_unfold_waypoint_evidence=progress.waypoint_evidence;
                    progress.settled
                })
            ]),
            seq([
                wait(20.0),
                once(|m| {
                    this.ramp_section_settle_evidence =
                        griffin_surface_ops::physical_ramp_hinges_settled(
                            this.ramp_sections_expected, griffin_spec::physical_ramp_hinge_settle_angle_tolerance_rad());
                    this.ramp_timeout = true;
                    this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-middle-unfold-settle");
                    true
                })
            ])
        ]),
        check(|m| this.ramp_timeout != true),
        once(|m| {
            this.ramp_middle_settle_evidence = this.ramp_section_settle_evidence;
            emit(griffin_surface_ramp_ops::unfold_event_contract().middle_settled);
            true
        }),
        once(|m| {
            this.ramp_motion_trace = [];
            this.ramp_motion_trace_last_tick = ();
            this.ramp_section_final_commanded = false;
            let toes = griffin_surface_ramp_ops::unfold_toes();
            if toes.ok != true {
                this.ramp_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-toe-unfold-command");
            } else {
                this.ramp_sections_expected = toes.expected_angles;
                this.ramp_section_motion = toes.motion;
            }
            true
        }),
        check(|m| this.ramp_timeout != true),
        par_race([
            seq([
                wait_until(|m| {
                    let trace = griffin_surface_ops::update_physical_ramp_motion_trace(
                        this.ramp_motion_trace, this.ramp_motion_trace_last_tick,
                        "toe-unfold");
                    this.ramp_motion_trace = trace.samples;
                    this.ramp_motion_trace_last_tick = trace.last_tick;
                    let tick = sim_tick();
                    let previous = this.ramp_settle_probe_tick;
                    if previous != () && tick >= previous && tick - previous < 6 {
                        return false;
                    }
                    this.ramp_settle_probe_tick = tick;
                    let progress=griffin_surface_ramp_ops::section_unfold_progress(
                        this.ramp_sections_expected,"toe",this.ramp_section_final_commanded,
                        this.ramp_unfold_waypoint_evidence,this.ramp_section_motion);
                    if progress.ok!=true {
                        this.ramp_timeout=true;
                        this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-toe-unfold-progress");
                        return true;
                    }
                    this.ramp_section_settle_evidence=progress.evidence;
                    this.ramp_sections_expected=progress.expected_angles;
                    this.ramp_section_final_commanded=progress.final_commanded;
                    this.ramp_section_motion=progress.motion;
                    this.ramp_unfold_waypoint_evidence=progress.waypoint_evidence;
                    progress.settled
                })
            ]),
            seq([
                wait(30.0),
                once(|m| {
                    this.ramp_section_settle_evidence =
                        griffin_surface_ops::physical_ramp_hinges_settled(
                            this.ramp_sections_expected, griffin_spec::physical_ramp_hinge_settle_angle_tolerance_rad());
                    this.ramp_timeout = true;
                    this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-toe-unfold-settle");
                    true
                })
            ])
        ]),
        check(|m| this.ramp_timeout != true),
        once(|m| {
            this.ramp_toe_settle_evidence = this.ramp_section_settle_evidence;
            emit(griffin_surface_ramp_ops::unfold_event_contract().toes_settled);
            true
        }),
        once(|m| {
            let plan=griffin_surface_ramp_ops::root_deployment_plan();
            this.ramp_terrain_plan=plan;
            this.ramp_deployment_mode=plan.mode;
            this.ramp_contact_geometry=if plan.mode=="terrain_contact" {griffin_ramp_contact::capture()} else {()};
            if plan.mode=="terrain_contact" && this.ramp_contact_geometry.ok!=true {
                this.ramp_timeout=true;
                this.ramp_deployment_settle_evidence=this.ramp_contact_geometry;
                this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-contact-geometry");
                return true;
            }
            this.ramp_deployment_expected=if plan.ok==true {plan.expected_angles} else {()};
            if this.ramp_deployment_expected!=() {
                for expected in this.ramp_sections_expected {
                    this.ramp_deployment_expected.push(expected);
                }
            }
            this.ramp_traversal_stable_since=();
            if this.ramp_deployment_expected == () {
                this.ramp_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-root-deployment-targets");
                return true;
            }
            this.ramp_motion_trace = [];
            this.ramp_motion_trace_last_tick = ();
            let ramps = griffin_surface_ramp_ops::deploy_roots(plan.expected_angles);
            if ramps.ok != true {
                this.ramp_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-root-deploy-command");
            }else{this.ramp_root_motion=ramps.motion;}
            true
        }),
        check(|m| this.ramp_timeout != true),
        par_race([
            seq([
                wait_until(|m| {
                    let trace = griffin_surface_ops::update_physical_ramp_motion_trace(
                        this.ramp_motion_trace, this.ramp_motion_trace_last_tick,
                        "root-deployment");
                    this.ramp_motion_trace = trace.samples;
                    this.ramp_motion_trace_last_tick = trace.last_tick;
                    let tick = sim_tick();
                    let previous = this.ramp_settle_probe_tick;
                    if previous != () && tick >= previous && tick - previous < 6 {
                        return false;
                    }
                    this.ramp_settle_probe_tick = tick;
                    let motion=griffin_surface_ramp_ops::root_motion_progress(this.ramp_root_motion);
                    if motion.ok!=true{
                        this.ramp_timeout=true;
                        this.phase_failure_reported=griffin_surface_mission_report::fail_phase(this,"ramp-root-deployment-progress");return true;
                    }
                    this.ramp_root_motion=motion.motion;
                    if !motion.complete{return false;}
                    let progress=griffin_surface_ramp_ops::traversal_settle_progress(
                        this.ramp_deployment_expected,this.ramp_traversal_stable_since,
                        this.ramp_contact_geometry,this.ramp_deployment_mode);
                    this.ramp_traversal_stable_since=progress.stable_since;
                    this.ramp_deployment_settle_evidence=progress.evidence;
                    progress.ok==true && progress.settled==true
                })
            ]),
            seq([
                wait(30.0),
                once(|m| {
                    let progress=griffin_surface_ramp_ops::traversal_settle_progress(
                        this.ramp_deployment_expected,this.ramp_traversal_stable_since,
                        this.ramp_contact_geometry,this.ramp_deployment_mode);
                    this.ramp_traversal_stable_since=progress.stable_since;
                    this.ramp_deployment_settle_evidence=progress.evidence;
                    this.ramp_timeout = true;
                    this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "ramp-root-deployment-settle");
                    true
                })
            ])
        ]),
        check(|m| this.ramp_timeout != true),
        once(|m| {
            this.ramps_deployed = true;
            emit(griffin_surface_ramp_ops::unfold_event_contract().roots_settled);
            griffin_controls::show_rover_release_actions();
            print("[griffin] all four ramp tracks passed measured deployment readiness");
            if is_unattended() {
                if release_rover(this, false) {
                    this.release_requested = true;
                } else {
                    this.ramp_timeout = true;
                    this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "adapter-release");
                }
            }
            true
        }),
    ])
}

fn landing_confirmation_task() {
    if is_unattended() {
        par_race([
            par_all([
                wait_for_from("lander_engine_cutoff", "/Griffin1SurfaceOps/Lander/GNC"),
                wait_for_from("lander_flight_handoff", "/Griffin1SurfaceOps/Lander/GNC"),
                wait_for_from("lander_touchdown", "/Griffin1SurfaceOps/Lander"),
            ]),
            seq([
                // This watchdog cannot create a PASS; the event branch must
                // complete the powered-descent and physical landing contract.
                wait(griffin_spec::landing_phase_timeout_s()),
                once(|m| {
                    this.phase_timeout = true;
                    this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "landing");
                    true
                }),
            ]),
        ])
    } else {
        // landing_status_task observes the qualified Modelica contact state.
        wait_until(|m| this.lander_settled)
    }
}

fn surface_mission_task() {
    let egress_route = griffin_surface_ops::surface_egress_task(find_path(ROVER));
    let route = griffin_surface_ops::surface_route_task(find_path(ROVER));
    let route_preflight = griffin_surface_ops::surface_route_preflight();
    seq([
        once(|m| {
            this.route_preflight = route_preflight;
            this.landing_setup_evidence = landing_setup_preflight();
            if this.landing_setup_evidence.ok != true {
                this.mission_ready = false;
                this.phase_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "landing-setup-preflight");
            } else {
                this.descent_route_presentation=griffin_surface_ops::present_descent_surface_route();
            }
            true
        }),
        check(|m| this.phase_timeout != true),
        par_race([
            wait_until(|m| {
                let evidence = griffin_surface_ops::guidance_assembly_mass_report();
                this.guidance_assembly_mass_evidence = evidence;
                evidence.ready == true
            }),
            seq([
                wait(griffin_spec::landing_phase_timeout_s()),
                once(|m| {
                    this.phase_timeout = true;
                    this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "guidance-assembly-mass-readiness");
                    true
                }),
            ]),
        ]),
        check(|m| this.phase_timeout != true),
        once(|m| {
            if !begin_descent(this) {
                this.mission_ready = false;
                this.phase_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "guidance-assembly-mass-contract");
            }
            true
        }),
        check(|m| this.phase_timeout != true),
        landing_confirmation_task(),
        // `par_race` succeeds when the timeout branch completes; stop the
        // mission immediately after its structured failure verdict instead of
        // falling through to touchdown/egress steps.
        check(|m| this.phase_timeout != true),
        once(|m| {
            let status = update_landing_status(this.lander_settled, this.touchdown_announced);
            if status.ok == true { this.lander_settled = status.landed; this.touchdown_announced = status.touchdown_announced; }
            true
        }),
        wait(1.5),
        once(|m| {
            // Preserve the autonomous post-touchdown dwell. Manual U starts
            // the independent hinge sequence whenever the operator requests.
            if is_unattended() { this.ramp_unfold_requested = true; }
            true
        }),
        wait_until(|m| this.ramps_deployed || this.ramp_timeout || this.phase_timeout),
        check(|m| this.phase_timeout != true),
        check(|m| this.ramp_timeout != true),
        // F and the HUD button share the same immediate detach request.
        wait_until(|m| this.release_requested || this.phase_timeout),
        check(|m| this.phase_timeout != true),
        // The command acknowledgement only means the request was accepted.
        // Wait until the physics-owned lifecycle has retired the live entity,
        // then hand rover control to the Twin.
        wait_until(|m| adapter_detach_complete()),
        once(|m| {
            complete_rover_release(m);
            this.rover_detached = true;
            true
        }),
        wait(0.25),
        once(|m| {
            let engaged = engage_rover(m);
            if engaged.ok == true {
                this.route_engaged = true;
                this.rover_brake_held = true;
            } else {
                this.phase_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "rover-engage");
            }
            true
        }),
        check(|m| this.phase_timeout != true),
        // The rover is released from a top-deck adapter several metres above
        // the pad. It must first drive across the authored deck and down the
        // selected physical ramp. This is an egress operation, not a settle
        // delay or a pose write; the next gate samples support only after the
        // ramp-exit leg has completed.
        once(|m| {
            let released = release_rover_settle_brake();
            if released.ok == true {
                this.rover_brake_held = false;
            } else {
                this.phase_timeout = true;
                this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "rover-brake-release");
            }
            true
        }),
        check(|m| this.phase_timeout != true),
        egress_route,
        // Wait on authoritative ground support and velocity rather than a
        // guessed delay before issuing survey-route torque. The height bound
        // is the source-backed post-release surface envelope.
        par_race([
                wait_until(|m| {
                    let rover = find_path(ROVER);
                    let tick = sim_tick();
                    let previous = this.rover_settle_probe_tick;
                    if previous != () && tick >= previous && tick - previous < 6 {
                        return false;
                    }
                    this.rover_settle_probe_tick = tick;
                    griffin_surface_ops::rover_route_settle_ready(rover)
                }),
            seq([
                // A free-body release should settle within a few seconds. If
                // it does not, report the physical state instead of allowing
                // the route task to hang until the outer harness expires.
                wait(griffin_spec::rover_settle_timeout_s()),
                once(|m| { this.phase_timeout = true; this.phase_failure_reported = griffin_surface_mission_report::fail_phase(this, "rover-settle"); true }),
            ]),
        ]),
        check(|m| this.phase_timeout != true),
        // Drive every leg through the shared navigation/SetPorts surface.  A
        // completion edge is emitted after each typed arrival so the existing
        // scenario evidence remains event-driven and repeatable.
        route,
        // `surface_route_task` is already the ordered completion gate: it
        // returns only after every route leg has reached its typed horizontal
        // arrival predicate. Waiting for the same events a second time here
        // races against events that were emitted by the completed child and
        // used to leave an otherwise successful mission at NO-VERDICT. The
        // completion edge remains observable through on_event; this boundary
        // records the child-task result directly for the final structured
        // verdict.
        once(|m| {
            let stopped=modelica_waypoint_stop(find_path(ROVER));
            if stopped==() || stopped.ok!=true {
                throw("FLIP completed mission guidance stop was rejected");
            }
            this.route_engaged=false;
            this.ramp_approach_reached = true;
            this.ramp_exit_reached = true;
            this.waypoint_1_reached = true;
            this.waypoint_2_reached = true;
            this.base_site_reached = true;
            griffin_surface_mission_report::finish_surface_ops(this);
            true
        }),
    ])
}

// Interactive status remains observed even if autonomous mission acceptance
// fails. Its failure verdict is retained; manual mechanism authority survives.
fn landing_status_task() {
    forever(seq([
        wait(0.1),
        once(|m| {
            let status = update_landing_status(this.lander_settled, this.touchdown_announced);
            if status.ok == true { this.lander_settled = status.landed; this.touchdown_announced = status.touchdown_announced; }
            true
        })
    ]))
}

fn task(me, ctx) {
    if griffin_compact_egress::enabled() {return par_all([compact_landing_task(),compact_manual_release_task()]);}
    // A semantic operator edge cancels the entire mission branch, including
    // pending settle/release leaves, before any later route write can run.
    let mission=par_race([surface_mission_task(),wait_until(|m| this.route_interrupted)]);
    if is_unattended() {
        // The final verdict reads the live qualified landing state, so keep it
        // observed until the mission completes rather than latching the first
        // post-touchdown sample taken while the hull is still rocking.
        par_all([
            ramp_unfold_task(),
            par_race([mission, landing_status_task()]),
        ])
    } else {
        let operator = par_all([ramp_unfold_task(), landing_status_task()]);
        par_race([mission, operator])
    }
}

// Keep the real descent/GNC and measured landing checks. The former twelve-
// hinge sequence and free drive-off cannot represent tethered FLIP egress.
// Deployment starts only on an explicit operator request. The shared tether
// controller qualifies preload and requests the real adapter release before
// accepting drive authority; landing alone cannot start deployment.
fn compact_landing_task() {
    seq([
        once(|m| {
            this.landing_setup_evidence=landing_setup_preflight();
            this.mission_ready=this.landing_setup_evidence.ok==true;
            this.phase_timeout=!this.mission_ready;
            if this.mission_ready {
                this.descent_route_presentation=griffin_surface_ops::present_descent_surface_route();
            }
            true
        }),
        check(|m| this.mission_ready),
        wait_until(|m| {
            this.guidance_assembly_mass_evidence=griffin_surface_ops::guidance_assembly_mass_report();
            this.guidance_assembly_mass_evidence.ready==true
        }),
        once(|m| {this.phase_timeout=!begin_descent(this);true}),
        check(|m| this.phase_timeout!=true),
        landing_confirmation_task(),
        check(|m| this.phase_timeout!=true),
        once(|m| {
            let prepare=get_twin_setting("mission.prepare_surface_route");
            if prepare!=true && prepare!=false {throw "mission.prepare_surface_route must be an authored boolean";}
            if prepare {
                let frame=griffin_surface_ops::landed_surface_route_frame();
                let updated=griffin_surface_ops::present_surface_route(frame);
                if updated==() || updated.ok!=true {throw("Landed route data could not follow the actual ramp frame");}
            }
            griffin_controls::show_touchdown_actions();
            emit("griffin_compact_egress_held",#{
                source_revision:this.landing_setup_evidence.source_revision,
                target_y:this.landing_setup_evidence.landing_target.actual_y,
                source_target_y:this.landing_setup_evidence.landing_target.expected_y,
                surface_y:this.landing_setup_evidence.landing_surface.measured_surface_y,
                source_surface_y:this.landing_setup_evidence.landing_surface.expected_surface_y,
                sample_tick:this.landing_setup_evidence.landing_surface.sample_tick});true
        })
    ])
}
fn compact_manual_release_task() {
    seq([
        wait_until(|m| this.release_requested),
        // Explicit manual release owns its authority. A noisy or unavailable
        // landing qualification must not silently hold an accepted HUD click.
        // Adapter retirement alone cannot release the mission's brake hold.
        wait_until(|m| adapter_detach_complete()),
        once(|m| {
            this.rover_detached=true;
            let brake=griffin_controls::hold_rover_brake();
            if brake==() || brake.ok!=true {throw("Detached FLIP could not retain its parking brake");}
            this.rover_brake_held=true;
            let manual=cmd("SetPorts",#{target:find_path(ROVER),writes:[["program_active",0.0],["autopilot_enable",0.0]]});
            if manual==() || manual.ok!=true {throw("Manual FLIP release could not retain operator authority");}
            let control=griffin_controls::control_rover();
            if control==() || control.ok!=true {throw("Detached FLIP could not acquire driving control");}
            complete_rover_release(m);
            griffin_controls::show_rover_controls();true
        }),
        wait_until(|m| !this.rover_brake_held)
    ])
}
