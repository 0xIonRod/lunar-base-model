// Griffin-1 landing + surface-operations scenario.
//
// Powered descent and rover steering remain in their Modelica domains. This
// compact FLIP mission lands and retains its adapter until an explicit manual
// release.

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
    let entity_reads = [find_path("/Griffin1SurfaceOps"), lander, gnc, propulsion, altimeter_model, imu,
        attitude_reference, attitude_propulsion, attitude_actuation, rover,
        lander_environment, altimeter];
    let entity_writes = [rover, gnc];
    // The tracking-camera program is presentation-only and is not guaranteed
    // to project as a live simulation entity in headless scene tests. Mission
    // behavior never reads it, so it must not block the mission dependency plan.
    let modelica_entities = [lander, gnc, propulsion, altimeter_model, imu,
        attitude_reference, attitude_propulsion, attitude_actuation, rover];
    entity_reads.push(find_path(LANDER+"/CompactEgress"));
    entity_reads.push(find_path(LANDER+"/CompactEgress/RouteEntryAnnotation"));
    let tether=find_path("/Griffin1SurfaceOps/EgressTether");
    if tether>=0 {
        entity_reads.push(tether);entity_writes.push(tether);modelica_entities.push(tether);
    }
    for station in ["FL", "FR", "RL", "RR"] {
        entity_reads.push(find_path(ROVER+"/Suspension_"+station+"/Wheel_"+station));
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
    if egress_observer>=0 {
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
    subscribe("griffin_rover_release_requested");
    subscribe("griffin_tethers_disconnect_requested");
    subscribe("griffin_gnc_engagement_requested");
    this.lander_settled = false;
    this.touchdown_announced = false;
    this.release_requested = false;
    this.rover_detached = false;
    this.mission_ready = true;
    this.phase_timeout = false;
    this.rover_brake_held = false;
    this.rover_egress_ready = false;
    this.rover_egress_block_notice = false;
    this.landing_setup_evidence = ();
    this.guidance_assembly_mass_evidence = ();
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

    if evt.name=="griffin_flip_tether_motion_requested" {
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

    if evt.name=="griffin_flip_egress_restraint_released" {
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
    if evt.name=="route_started"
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

    // Selection can happen through the native viewport as well as our helper.
    // Explain a mechanically blocked drive attempt on that same input edge.
    if evt.name=="intent.edge" && evt.source==rover && griffin_controls::rover_attached() {
        griffin_controls::show_mounted_rover_controls();
    }

    // Adapter release does not grant manual drive. Retain the mission's
    // parking hold until the authenticated restraint-release handoff passes
    // the live ground, clearance and native wrench checks.
    if evt.name=="intent.edge"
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

    if evt.name == "griffin_rover_release_requested" {
        if this.release_requested {
            if !this.rover_detached {griffin_controls::show_rover_release_pending();}
            return;
        }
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

    if evt.name == "lander_touchdown" && evt.source == lander {
        let status = update_landing_status(this.lander_settled, this.touchdown_announced);
        if status.ok == true { this.lander_settled = status.landed; this.touchdown_announced = status.touchdown_announced; }
        return;
    }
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
            griffin_controls::show_hint(if griffin_controls::compact_tether_installed() {"FLIP deployment waits for confirmed landing."}else{"LANDING NOT CONFIRMED: manual DETACH ROVER remains available."});
        } else if status.landed && !previously_landed && already_announced {
            // Restore the live contact notice after suspension settling without
            // announcing touchdown again or resetting the egress action phase.
            griffin_controls::show_touchdown_actions();
        }
    }
    status
}

fn on_stop(me, ctx) {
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
    let writes=[["throttle",0.0],["steer",0.0],["brake",1.0],["program_active",0.0],["autopilot_enable",0.0]];
    let brake = cmd("SetPorts", #{target: rover,writes:writes});
    if brake == () || brake.ok != true {
        notify_kind("FLIP release brake was rejected.", "error");
        return false;
    }
    let held=griffin_controls::hold_rover_brake();
    if held==() || held.ok!=true {
        notify_kind("FLIP release parking hold was rejected.", "error");
        return false;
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
    mission_notice("FLIP adapter detached; the brake stays on until tethered descent, four-wheel contact, and unloaded line release pass.", "info");
    print("[griffin] FLIP payload adapter detached");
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
        // The touchdown event handler records the qualified Modelica contact state.
        wait_until(|m| this.lander_settled)
    }
}



fn task(me, ctx) {
    par_all([compact_landing_task(),compact_manual_release_task()])
}

// Keep the real descent/GNC and measured landing checks. Deployment starts
// only on an explicit operator request. The shared tether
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
                if updated==() || updated.ok!=true {throw("Landed route data could not follow the actual egress frame");}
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
