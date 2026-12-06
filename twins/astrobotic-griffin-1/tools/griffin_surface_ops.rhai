// Griffin-1 surface-operations tools.
//
// This Twin-local library owns reusable mission presentation and route policy.
// Physical descent, contact, the compact egress tracks, the adapter joint, and
// drivetrain remain authored in USD/Modelica and are commanded through the
// normal Rhai verbs. The functions are intentionally useful from other
// Griffin scenarios as well as the production surface-operations scenario.



/// Start the mission on the lander follow camera. This is the only automatic
/// view change; later phases leave the camera wherever the operator put it.
fn follow_lander() {
    follow(find_path("/Griffin1SurfaceOps/Lander"));
}

/// Enable descent guidance only after mission preflight has accepted the
/// current dynamic joint-island mass and its source-linked unit contract.
fn arm_descent_guidance() {
    let gnc = find_path("/Griffin1SurfaceOps/Lander/GNC");
    if gnc < 0 {
        return #{ok: false, error: "lander guidance entity is unavailable"};
    }
    let result = cmd("SetPorts", #{target: gnc, writes: [["engage", 1.0]]});
    if result == () || result.ok != true {
        return #{ok: false, error: "descent guidance rejected mission authority"};
    }
    #{ok: true, guidance: gnc}
}

fn _surface_batch_port(ports, name, direction) {
    if ports == () { return (); }
    for port in ports {
        if port.name == name && port.direction == direction { return port; }
    }
    ()
}

fn _surface_batch_value(ports, name, direction) {
    let port = _surface_batch_port(ports, name, direction);
    if port == () { return (); }
    port.value
}

// Per-engine values in typed engine order; () when any engine is unread.
fn _surface_engine_values(ports, port) {
    let values = [];
    for name in griffin_spec::main_engine_names() {
        let value = _surface_batch_value(ports, griffin_spec::main_engine_port(name, port), "out");
        if value == () { return (); }
        values.push(value);
    }
    values
}

fn _surface_engine_total(ports, port) {
    let values = _surface_engine_values(ports, port);
    if values == () { return (); }
    let total = 0.0;
    for value in values { total += value; }
    total
}

fn _surface_batch_unit_identity(port) {
    if port == () { return (); }
    let metadata = port.metadata;
    if metadata == () { return (); }
    let unit = metadata.unit;
    if unit == () { return (); }
    unit.id
}

// Verify that descent guidance consumes the complete mass of the lander's
// current dynamic joint island. ReadPortsBatch gives both endpoints one tick;
// a missing/invalid solver mass stays an explicit failure and cannot become a
// point-mass estimate.
fn guidance_assembly_mass_report() {
    let lander = find_path("/Griffin1SurfaceOps/Lander");
    let gnc = find_path("/Griffin1SurfaceOps/Lander/GNC");
    if lander == () || gnc == () || lander < 0 || gnc < 0 {
        return #{ok: false, ready: true, error: "lander or guidance entity is unavailable",
            lander: lander, guidance: gnc};
    }
    let targets = [
        #{api_id: lander, port_names: ["dynamic_joint_island_mass_kg",
            "dynamic_joint_island_mass_valid"]},
        #{api_id: gnc, port_names: ["vehicle_mass", "mass_properties_valid"]}
    ];
    let snapshot = read_ports_batch(targets);
    if snapshot == () || snapshot.sim_tick == () || snapshot.entities == ()
        || snapshot.entities.len() != targets.len() {
        return #{ok: false, ready: true,
            error: "joint-island mass and guidance ports are not available in one tick snapshot",
            sim_tick: if snapshot == () { () } else { snapshot.sim_tick },
            snapshot: snapshot};
    }
    let assembly_mass = _surface_batch_port(snapshot.entities[0].ports,
        "dynamic_joint_island_mass_kg", "out");
    let assembly_valid = _surface_batch_port(snapshot.entities[0].ports,
        "dynamic_joint_island_mass_valid", "out");
    let guidance_mass = _surface_batch_port(snapshot.entities[1].ports,
        "vehicle_mass", "in");
    let guidance_valid = _surface_batch_port(snapshot.entities[1].ports,
        "mass_properties_valid", "in");
    if assembly_mass == () || assembly_valid == ()
        || guidance_mass == () || guidance_valid == () {
        return #{ok: false, ready: true,
            error: "required mass measurement or guidance input port is missing",
            sim_tick: snapshot.sim_tick, ports: snapshot.entities};
    }
    let mass = assembly_mass.value;
    let valid = assembly_valid.value;
    let commanded_mass = guidance_mass.value;
    let commanded_valid = guidance_valid.value;
    let mass_unit = _surface_batch_unit_identity(assembly_mass);
    let guidance_unit = _surface_batch_unit_identity(guidance_mass);
    let tolerance = griffin_spec::guidance_assembly_mass_tolerance_kg();
    if mass_unit != "kg" || guidance_unit != "kg"
        || tolerance == () || !tolerance.is_finite() || tolerance < 0.0 {
        return #{ok: false, ready: true,
            error: "mass units or SysML comparison tolerance are missing or invalid",
            sim_tick: snapshot.sim_tick, mass_unit: mass_unit,
            guidance_unit: guidance_unit, tolerance_kg: tolerance};
    }
    if valid == () || commanded_valid == ()
        || (valid != 0.0 && valid != 1.0)
        || (commanded_valid != 0.0 && commanded_valid != 1.0) {
        return #{ok: false, ready: true,
            error: "mass validity ports violate their exact 0-or-1 contract",
            sim_tick: snapshot.sim_tick, mass_valid: valid,
            guidance_mass_valid: commanded_valid};
    }
    if valid == 0.0 || commanded_valid == 0.0 {
        return #{ok: false, ready: false,
            error: "waiting for the complete solver mass to propagate to guidance",
            sim_tick: snapshot.sim_tick, assembly_mass_kg: mass,
            guidance_mass_kg: commanded_mass, mass_valid: valid,
            guidance_mass_valid: commanded_valid, mass_unit: mass_unit,
            guidance_unit: guidance_unit, tolerance_kg: tolerance};
    }
    if mass == () || commanded_mass == ()
        || !mass.is_finite() || !commanded_mass.is_finite()
        || mass <= 0.0 || commanded_mass <= 0.0 {
        return #{ok: false, ready: true,
            error: "a validity-true mass sample is not finite and positive",
            sim_tick: snapshot.sim_tick, assembly_mass_kg: mass,
            guidance_mass_kg: commanded_mass, mass_unit: mass_unit,
            guidance_unit: guidance_unit, tolerance_kg: tolerance};
    }
    let difference = (commanded_mass - mass).abs();
    let ok = difference <= tolerance;
    #{ok: ok, ready: true,
        error: if ok { "" } else { "guidance is not using the complete valid dynamic joint-island mass" },
        sim_tick: snapshot.sim_tick, assembly_mass_kg: mass,
        guidance_mass_kg: commanded_mass, difference_kg: difference,
        mass_valid: valid, guidance_mass_valid: commanded_valid,
        mass_unit: mass_unit, guidance_unit: guidance_unit,
        tolerance_kg: tolerance}
}

// Compact, named telemetry probe for the landing study.  This replaces ad-hoc
// multi-line REPL expressions: the same function can be called from the
// Editor, an API Rhai client, or a repeatability harness and returns the exact
// values that the scenario's landing gates consume.
fn landing_gate_report() {
    let lander = find_path("/Griffin1SurfaceOps/Lander");
    let gnc = find_path("/Griffin1SurfaceOps/Lander/GNC");
    let environment = find_path("/Griffin1SurfaceOps/Lander/Environment");
    let altimeter = find_path("/Griffin1SurfaceOps/Lander/Altimeter");
    let altimeter_model = find_path("/Griffin1SurfaceOps/Lander/Altimeter/Model");
    let imu = find_path("/Griffin1SurfaceOps/Lander/IMU");
    let attitude_reference = find_path("/Griffin1SurfaceOps/Lander/AttitudeReference");
    let attitude_propulsion = find_path("/Griffin1SurfaceOps/Lander/AttitudePropulsion");
    let propulsion = find_path("/Griffin1SurfaceOps/Lander/MainPropulsion");
    let attitude_actuation = find_path("/Griffin1SurfaceOps/Lander/AttitudeActuation");
    let lander_port_names = [
        "all_legs_contact", "upright_axis_y", "ground_speed", "descent_speed",
        "angular_speed", "maximum_leg_speed", "landing_contact", "touchdown",
        "dynamic_joint_island_mass_kg", "dynamic_joint_island_mass_valid",
        "engine_cutoff_contact", "landing_handoff", "desired_tilt_x", "desired_tilt_z",
        "torque_x", "torque_y", "torque_z", "leg_contact_px", "leg_contact_nx",
        "leg_contact_pz", "leg_contact_nz", "leg_force_px", "leg_force_nx",
        "leg_force_pz", "leg_force_nz", "leg_displacement_px", "leg_displacement_nx",
        "leg_displacement_pz", "leg_displacement_nz", "leg_velocity_px", "leg_velocity_nx",
        "leg_velocity_pz", "leg_velocity_nz", "throttle", "piloted",
        "external_throttle", "guidance_throttle"
    ];
    let gnc_port_names = [
        "target_distance_m", "target_zone_gate", "target_recovery_gate", "any_leg_contact",
        "landing_handoff_request", "landing_engine_cutoff_request", "engage", "piloted",
        "flight_authority_gate", "engine_alignment_gate_output", "thrust_vertical_projection",
        "vertical_limiter_output", "thrust_accel", "lateral_accel_magnitude",
        "lateral_accel_x", "lateral_accel_z", "lateral_support_vertical_command",
        "altitude_above_target", "unsaturated_throttle", "pid_y_command",
        "altimeter_altitude_confidence", "vehicle_mass", "max_thrust",
        "mass_properties_valid",
        "throttle_cmd", "pitch_cmd", "roll_cmd"
    ];
    let attitude_actuation_port_names = [
        "desired_torque_x", "desired_torque_y", "desired_torque_z",
        "pitch_pos_a_valve", "pitch_pos_b_valve", "pitch_neg_a_valve", "pitch_neg_b_valve",
        "roll_pos_a_valve", "roll_pos_b_valve", "roll_neg_a_valve", "roll_neg_b_valve",
        "yaw_pos_a_valve", "yaw_pos_b_valve", "yaw_neg_a_valve", "yaw_neg_b_valve"
    ];
    let rcs_jets = griffin_spec::rcs_port_mapping();
    let rcs_model_paths = [];
    let rcs_valve_port_names = [];
    let rcs_thrust_port_names = [];
    for jet in rcs_jets {
        rcs_model_paths.push("/Griffin1SurfaceOps/Lander/AttitudePropulsion/" + jet.model_name);
        rcs_valve_port_names.push(jet.valve_port);
        rcs_thrust_port_names.push(jet.thrust_port);
    }
    let propulsion_port_names = ["vehicle_mass_kg", "propellant_mass"];
    for name in griffin_spec::main_engine_names() {
        for port in ["thrust_n", "maximum_thrust_n", "activity"] {
            propulsion_port_names.push(griffin_spec::main_engine_port(name, port));
        }
    }
    let attitude_reference_port_names = ["error_x", "error_z"];
    let control_targets = [
        #{api_id: lander, port_names: lander_port_names},
        #{api_id: gnc, port_names: gnc_port_names},
        #{api_id: attitude_actuation, port_names: attitude_actuation_port_names},
        #{api_id: attitude_propulsion, port_names: rcs_thrust_port_names},
        #{api_id: propulsion, port_names: propulsion_port_names},
        #{api_id: attitude_reference, port_names: attitude_reference_port_names}
    ];
    let control_snapshot = read_ports_batch(control_targets);
    if control_snapshot == () || control_snapshot.sim_tick == ()
        || control_snapshot.entities == () || control_snapshot.entities.len() != control_targets.len() {
        return #{ok: false, error: "coherent lander control-port snapshot is unavailable",
            entities: control_targets, snapshot: control_snapshot};
    }
    let rcs_step_snapshot = read_modelica_step_samples([
        #{api_id: attitude_propulsion,
            input_names: rcs_valve_port_names,
            output_names: rcs_thrust_port_names}
    ]);
    let rcs_parameter_snapshot = query("QueryUsdPrims", #{
        paths: rcs_model_paths,
        attrs: ["inputs:f_nom_n"]
    });
    let rcs_step_port_evidence = [];
    let attitude_propulsion_ports = control_snapshot.entities[3].ports;
    let attitude_actuation_ports = control_snapshot.entities[2].ports;
    if rcs_step_snapshot != () && rcs_step_snapshot.entities != ()
        && rcs_step_snapshot.entities.len() == 1
        && rcs_parameter_snapshot != () && rcs_parameter_snapshot.records != () {
        let sample = rcs_step_snapshot.entities[0].sample;
        for index in 0..rcs_jets.len() {
            let jet = rcs_jets[index];
            let latest_actuator_command = _surface_batch_value(attitude_actuation_ports, jet.valve_port, "out");
            let sampled_valve = if sample == () { () }
                else { sample.sampled_inputs[jet.valve_port] };
            let measured_thrust = if sample == () { () }
                else { sample.sampled_outputs[jet.thrust_port] };
            let nominal_force = ();
            for record in rcs_parameter_snapshot.records {
                if record.path == rcs_model_paths[index] {
                    nominal_force = record.attrs["inputs:f_nom_n"];
                    break;
                }
            }
            let expected_thrust = if sampled_valve == () || nominal_force == () { () }
                else {
                    let effective_valve = sampled_valve;
                    if effective_valve < 0.0 { effective_valve = 0.0; }
                    if effective_valve > 1.0 { effective_valve = 1.0; }
                    effective_valve * nominal_force
                };
            let thrust_residual = if expected_thrust == () || measured_thrust == () { () }
                else { measured_thrust - expected_thrust };
            rcs_step_port_evidence.push(#{
                path: rcs_model_paths[index],
                api_id: attitude_propulsion,
                actuator_command_sample_tick: control_snapshot.sim_tick,
                latest_actuator_command: latest_actuator_command,
                accepted_valve_input: sampled_valve,
                measured_thrust_n: measured_thrust,
                nominal_force_n: nominal_force,
                thrust_from_accepted_input_n: expected_thrust,
                thrust_residual_n: thrust_residual
            });
        }
    }
    let lander_ports = control_snapshot.entities[0].ports;
    let gnc_ports = control_snapshot.entities[1].ports;
    let propulsion_ports = control_snapshot.entities[4].ports;
    let attitude_reference_ports = control_snapshot.entities[5].ports;
    let pose = query("QueryUsdPrim", #{
        path: "/Griffin1SurfaceOps/Lander",
        attrs: ["xformOp:translate"]
    });
    let physics = query("QueryPhysicsState", #{id: lander});
    let target_pose = query("QueryUsdPrim", #{
        path: "/Griffin1SurfaceOps/LandingTarget",
        attrs: ["xformOp:translate"]
    });
    let lander_port_snapshot = control_snapshot.entities[0];
    let leg_names = ["LegPX", "LegNX", "LegPZ", "LegNZ"];
    let leg_contact_geometry = [];
    let contact_names = ["leg_contact_px", "leg_contact_nx", "leg_contact_pz", "leg_contact_nz"];
    let force_names = ["leg_force_px", "leg_force_nx", "leg_force_pz", "leg_force_nz"];
    let displacement_names = ["leg_displacement_px", "leg_displacement_nx", "leg_displacement_pz", "leg_displacement_nz"];
    let velocity_names = ["leg_velocity_px", "leg_velocity_nx", "leg_velocity_pz", "leg_velocity_nz"];
    if lander_port_snapshot != () && lander_port_snapshot.ports != () {
        for index in 0..leg_names.len() {
            let leg_path = "/Griffin1SurfaceOps/Lander/" + leg_names[index];
            let leg_pose = query("QueryUsdPrim", #{path: leg_path, attrs: ["xformOp:translate"]});
            let foot_path = leg_path + "/LandingLegVisual/FootPadCollider";
            let foot_pose = query("QueryUsdPrim", #{path: foot_path, attrs: ["xformOp:translate"]});
            let contact = _named_batch_port(lander_port_snapshot.ports, contact_names[index], "in");
            let force = _named_batch_port(lander_port_snapshot.ports, force_names[index], "in");
            let displacement = _named_batch_port(lander_port_snapshot.ports, displacement_names[index], "in");
            let leg_velocity = _named_batch_port(lander_port_snapshot.ports, velocity_names[index], "in");
            leg_contact_geometry.push(#{
                name: leg_names[index],
                leg_position: if leg_pose == () { () } else { leg_pose.world_position },
                footpad_center: if foot_pose == () { () } else { foot_pose.world_position },
                contact: if contact == () { () } else { contact.value },
                contact_force_n: if force == () { () } else { force.value },
                suspension_displacement_m: if displacement == () { () } else { displacement.value },
                suspension_velocity_mps: if leg_velocity == () { () } else { leg_velocity.value }
            });
        }
    }
    let rover = find_path("/Griffin1SurfaceOps/FLIP");
    let rover_physics = query("QueryPhysicsState", #{id: rover});
    let rover_settle = rover_route_settle_report(rover);
    // Topology/performance is sampled only at an explicit diagnostic gate;
    // keeping it out of per-tick control avoids turning a useful probe into a
    // source of allocations during a mission.
    let physics_performance = query("PhysicsPerformance", #{});
    let report = #{
        control_port_sample_tick: control_snapshot.sim_tick,
        rcs_command_sample_tick: control_snapshot.sim_tick,
        rcs_step_sample_tick: if rcs_step_snapshot == () { () } else { rcs_step_snapshot.sim_tick },
        rcs_step_port_evidence: rcs_step_port_evidence,
        rcs_step_snapshot: rcs_step_snapshot,
        rcs_parameter_snapshot: rcs_parameter_snapshot,
        modelica_clocks: [
            #{path: "Lander", current_time_s: get(lander, "ModelicaModel.current_time"),
                communication_period_s: get(lander, "ModelicaModel.communication_period_secs")},
            #{path: "GNC", current_time_s: get(gnc, "ModelicaModel.current_time"),
                communication_period_s: get(gnc, "ModelicaModel.communication_period_secs")},
            #{path: "AttitudeReference", current_time_s: get(attitude_reference, "ModelicaModel.current_time"),
                communication_period_s: get(attitude_reference, "ModelicaModel.communication_period_secs")},
            #{path: "AttitudeActuation", current_time_s: get(attitude_actuation, "ModelicaModel.current_time"),
                communication_period_s: get(attitude_actuation, "ModelicaModel.communication_period_secs")},
            #{path: "AttitudePropulsion", current_time_s: get(attitude_propulsion, "ModelicaModel.current_time"),
                communication_period_s: get(attitude_propulsion, "ModelicaModel.communication_period_secs")},
            #{path: "MainPropulsion", current_time_s: get(propulsion, "ModelicaModel.current_time"),
                communication_period_s: get(propulsion, "ModelicaModel.communication_period_secs")},
            #{path: "Altimeter", current_time_s: get(altimeter_model, "ModelicaModel.current_time"),
                communication_period_s: get(altimeter_model, "ModelicaModel.communication_period_secs")}
        ],
        position: if pose == () { [] } else { pose.world_position },
        physics_state: physics,
        landing_target_position: if target_pose == () { () } else { target_pose.world_position },
        leg_contact_geometry: leg_contact_geometry,
        minimum_leg_compression_m: get(lander, "minimum_leg_compression"),
        rover_physics_state: rover_physics,
        rover_settle: rover_settle,
        physics_performance: physics_performance,
        rover_brake_command: get(rover, "brake"),
        rover_throttle_command: get(rover, "throttle"),
        rover_steer_command: get(rover, "steer"),
        all_legs_contact: _surface_batch_value(lander_ports, "all_legs_contact", "out"),
        upright_axis_y: _surface_batch_value(lander_ports, "upright_axis_y", "in"),
        ground_speed: _surface_batch_value(lander_ports, "ground_speed", "out"),
        descent_speed: _surface_batch_value(lander_ports, "descent_speed", "out"),
        angular_speed: _surface_batch_value(lander_ports, "angular_speed", "out"),
        maximum_leg_speed: _surface_batch_value(lander_ports, "maximum_leg_speed", "out"),
        landing_contact: _surface_batch_value(lander_ports, "landing_contact", "out"),
        touchdown: _surface_batch_value(lander_ports, "touchdown", "out"),
        engine_cutoff_contact: _surface_batch_value(lander_ports, "engine_cutoff_contact", "out"),
        landing_handoff: _surface_batch_value(lander_ports, "landing_handoff", "in"),
        target_distance_m: _surface_batch_value(gnc_ports, "target_distance_m", "out"),
        target_zone_gate: _surface_batch_value(gnc_ports, "target_zone_gate", "out"),
        target_recovery_gate: _surface_batch_value(gnc_ports, "target_recovery_gate", "out"),
        any_leg_contact: _surface_batch_value(gnc_ports, "any_leg_contact", "in"),
        landing_handoff_request: _surface_batch_value(gnc_ports, "landing_handoff_request", "out"),
        landing_engine_cutoff_request: _surface_batch_value(gnc_ports, "landing_engine_cutoff_request", "out"),
        guidance_engage: _surface_batch_value(gnc_ports, "engage", "in"),
        guidance_piloted: _surface_batch_value(gnc_ports, "piloted", "in"),
        guidance_authority: _surface_batch_value(gnc_ports, "flight_authority_gate", "out"),
        guidance_alignment: _surface_batch_value(gnc_ports, "engine_alignment_gate_output", "out"),
        guidance_vertical_projection: _surface_batch_value(gnc_ports, "thrust_vertical_projection", "out"),
        guidance_vertical_command: _surface_batch_value(gnc_ports, "vertical_limiter_output", "out"),
        guidance_thrust_accel: _surface_batch_value(gnc_ports, "thrust_accel", "out"),
        guidance_lateral_accel_magnitude: _surface_batch_value(gnc_ports, "lateral_accel_magnitude", "out"),
        guidance_lateral_accel_x: _surface_batch_value(gnc_ports, "lateral_accel_x", "out"),
        guidance_lateral_accel_z: _surface_batch_value(gnc_ports, "lateral_accel_z", "out"),
        guidance_lateral_support_vertical_command: _surface_batch_value(gnc_ports, "lateral_support_vertical_command", "out"),
        guidance_altitude_above_target: _surface_batch_value(gnc_ports, "altitude_above_target", "out"),
        guidance_unsaturated_throttle: _surface_batch_value(gnc_ports, "unsaturated_throttle", "out"),
        guidance_pid_y: _surface_batch_value(gnc_ports, "pid_y_command", "out"),
        guidance_altimeter_confidence: _surface_batch_value(gnc_ports, "altimeter_altitude_confidence", "in"),
        guidance_vehicle_mass_kg: _surface_batch_value(gnc_ports, "vehicle_mass", "in"),
        guidance_mass_properties_valid: _surface_batch_value(gnc_ports, "mass_properties_valid", "in"),
        dynamic_joint_island_mass_kg: _surface_batch_value(lander_ports, "dynamic_joint_island_mass_kg", "out"),
        dynamic_joint_island_mass_valid: _surface_batch_value(lander_ports, "dynamic_joint_island_mass_valid", "out"),
        guidance_max_thrust_n: _surface_batch_value(gnc_ports, "max_thrust", "in"),
        main_engine_thrust_n: _surface_engine_total(propulsion_ports, "thrust_n"),
        main_engine_maximum_thrust_n: _surface_engine_total(propulsion_ports, "maximum_thrust_n"),
        main_engine_activity: _surface_engine_values(propulsion_ports, "activity"),
        propulsion_vehicle_mass_kg: _surface_batch_value(propulsion_ports, "vehicle_mass_kg", "out"),
        propellant_mass_kg: _surface_batch_value(propulsion_ports, "propellant_mass", "out"),
        guidance_nav_y: get(gnc, "navigation.nav_pos_y"),
        guidance_nav_velocity_y: get(gnc, "navigation.nav_vel_y"),
        guidance_nav_acceleration_y: get(gnc, "navigation.navigation_accel_y"),
        guidance_nav_x: get(gnc, "navigation.nav_pos_x"),
        guidance_nav_z: get(gnc, "navigation.nav_pos_z"),
        guidance_nav_velocity_x: get(gnc, "navigation.nav_vel_x"),
        guidance_nav_velocity_z: get(gnc, "navigation.nav_vel_z"),
        guidance_nav_acceleration_x: get(gnc, "navigation.navigation_accel_x"),
        guidance_nav_acceleration_z: get(gnc, "navigation.navigation_accel_z"),
        guidance_altitude_position_error: get(gnc, "navigation.altitude_position_error"),
        guidance_altitude_observer_authority: get(gnc, "navigation.altitude_observation_authority.acquisition"),
        guidance_altimeter_vehicle_position_y: get(gnc, "altimeter_vehicle_position_y"),
        environment_gravity_x: get(environment, "gravity_x"),
        environment_gravity_y: get(environment, "gravity_y"),
        environment_gravity_z: get(environment, "gravity_z"),
        imu_raw_sample_valid: get(imu, "raw_sample_valid"),
        imu_raw_acceleration_y: get(imu, "raw_acceleration_y"),
        imu_specific_force_y: get(imu, "specific_force_y"),
        imu_attitude_quaternion: [get(imu, "attitude_quat_w"), get(imu, "attitude_quat_x"),
            get(imu, "attitude_quat_y"), get(imu, "attitude_quat_z")],
        measured_attitude_error: [
            _surface_batch_value(attitude_reference_ports, "error_x", "out"),
            _surface_batch_value(attitude_reference_ports, "error_z", "out")],
        desired_tilt: [
            _surface_batch_value(lander_ports, "desired_tilt_x", "out"),
            _surface_batch_value(lander_ports, "desired_tilt_z", "out")],
        requested_body_torque: [
            _surface_batch_value(lander_ports, "torque_x", "out"),
            _surface_batch_value(lander_ports, "torque_y", "out"),
            _surface_batch_value(lander_ports, "torque_z", "out")],
        allocator_input_torque: [
            _surface_batch_value(attitude_actuation_ports, "desired_torque_x", "in"),
            _surface_batch_value(attitude_actuation_ports, "desired_torque_y", "in"),
            _surface_batch_value(attitude_actuation_ports, "desired_torque_z", "in")],
        allocator_port_records: attitude_actuation_ports,
        rcs_pitch_positive_a_thrust: _surface_batch_value(attitude_propulsion_ports, "pitch_pos_a_thrust_n", "out"),
        rcs_pitch_negative_a_thrust: _surface_batch_value(attitude_propulsion_ports, "pitch_neg_a_thrust_n", "out"),
        rcs_roll_positive_a_thrust: _surface_batch_value(attitude_propulsion_ports, "roll_pos_a_thrust_n", "out"),
        rcs_roll_negative_a_thrust: _surface_batch_value(attitude_propulsion_ports, "roll_neg_a_thrust_n", "out"),
        rcs_roll_positive_b_thrust: _surface_batch_value(attitude_propulsion_ports, "roll_pos_b_thrust_n", "out"),
        rcs_roll_negative_b_thrust: _surface_batch_value(attitude_propulsion_ports, "roll_neg_b_thrust_n", "out"),
        rcs_roll_positive_a_valve: _surface_batch_value(attitude_actuation_ports, "roll_pos_a_valve", "out"),
        rcs_roll_negative_a_valve: _surface_batch_value(attitude_actuation_ports, "roll_neg_a_valve", "out"),
        rcs_roll_positive_b_valve: _surface_batch_value(attitude_actuation_ports, "roll_pos_b_valve", "out"),
        rcs_roll_negative_b_valve: _surface_batch_value(attitude_actuation_ports, "roll_neg_b_valve", "out"),
        ray_hit_valid: get(altimeter, "ray_hit_valid"),
        ray_distance_m: get(altimeter, "ray_distance"),
        ray_hit_position_y: get(altimeter, "ray_hit_position_y"),
        altimeter_ray_direction_nav_y: get(altimeter_model, "ray_direction_nav_y"),
        altimeter_vertical_projection: get(altimeter_model, "vertical_projection"),
        altimeter_minimum_vertical_projection: get(altimeter_model, "minimum_vertical_projection"),
        altimeter_range_m: get(altimeter_model, "range_m"),
        altimeter_range_valid: get(altimeter_model, "range_valid"),
        altimeter_range_confidence: get(altimeter_model, "range_confidence"),
        altimeter_vehicle_position_y: get(altimeter_model, "vehicle_position_y"),
        altimeter_input_ray_distance_m: get(altimeter_model, "ray_distance_m"),
        altimeter_input_ray_valid: get(altimeter_model, "ray_hit_valid"),
        airframe_piloted: _surface_batch_value(lander_ports, "piloted", "in"),
        airframe_external_throttle: _surface_batch_value(lander_ports, "external_throttle", "in"),
        airframe_guidance_throttle_input: _surface_batch_value(lander_ports, "guidance_throttle", "in"),
        guidance_throttle_cmd: _surface_batch_value(gnc_ports, "throttle_cmd", "out"),
        airframe_commanded_throttle: get(lander, "cmd_throttle"),
        airframe_filtered_pilot_throttle: get(lander, "filter_throttle"),
        throttle_cmd: get(gnc, "throttle_cmd"),
        lander_throttle: get(lander, "throttle"),
        pitch_cmd: get(gnc, "pitch_cmd"),
        roll_cmd: get(gnc, "roll_cmd")
    };
    print("[griffin] landing gates: pos=" + report.position
        + " legs=" + report.all_legs_contact
        + " upright=" + report.upright_axis_y
        + " ground=" + report.ground_speed + "m/s"
        + " descent=" + report.descent_speed + "m/s"
        + " angular=" + report.angular_speed + "rad/s"
        + " landing=" + report.landing_contact
        + " touchdown=" + report.touchdown
        + " handoff=" + report.landing_handoff);
    report
}

/// Return the generic physics/topology snapshot used by Twin diagnostics.
/// This is intentionally a thin Rhai name over the core query: no component
/// count or detach bookkeeping is reimplemented in the Twin.
fn physics_performance() {
    query("PhysicsPerformance", #{})
}

// Small observation payload for fixed-clock acceptance tests.  Keep the
// verbose landing_gate_report available for interactive diagnostics, but do
// not retain its nested physics snapshots in a per-tick test state map.
fn landing_stability_dependencies() {
    let ROOT = "/Griffin1SurfaceOps";
    let lander = find_path(ROOT + "/Lander");
    let gnc = find_path(ROOT + "/Lander/GNC");
    let propulsion = find_path(ROOT + "/Lander/MainPropulsion");
    let altimeter = find_path(ROOT + "/Lander/Altimeter/Model");
    #{modelica_entities: [lander, gnc, propulsion, altimeter],
      entity_reads: [lander, gnc, propulsion, altimeter], entity_writes: [],
      query_reads: ["AnalyzeSysml", "ValidateSysml", "ReadActiveTwinContract",
        "QueryUsdPrim", "QueryPhysicsState"], required_inputs: [#{owner: "sysml.twin-analysis", identity: twin_source_identity()}]}
}


fn landing_stability_sample() {
    let lander = find_path("/Griffin1SurfaceOps/Lander");
    let gnc = find_path("/Griffin1SurfaceOps/Lander/GNC");
    let propulsion = find_path("/Griffin1SurfaceOps/Lander/MainPropulsion");
    let altimeter = find_path("/Griffin1SurfaceOps/Lander/Altimeter/Model");
    if lander == () || lander < 0 {
        return #{ok: false, error: "lander entity is missing", lander: lander};
    }
    let pose = query("QueryUsdPrim", #{
        path: "/Griffin1SurfaceOps/Lander",
        attrs: ["xformOp:translate"]
    });
    let physics = query("QueryPhysicsState", #{id: lander});
    if pose == () || pose.ok == false || pose.world_position == ()
        || physics == () || physics.ok == false
        || physics.physics_state_ready != true {
        return #{ok: false, error: "lander pose or physics state is unavailable",
            lander: lander, pose: pose, physics: physics};
    }
    let linear = physics.linear_velocity_mps;
    let angular = physics.angular_velocity_radps;
    let up = world_up3(lander);
    if linear == () || linear.len() != 3 || angular == () || angular.len() != 3
        || up == () {
        return #{ok: false, error: "lander velocity or attitude is unavailable",
            lander: lander, linear_velocity_mps: linear,
            angular_velocity_radps: angular, up: up};
    }
    let ground_speed = (linear[0] * linear[0] + linear[2] * linear[2]).sqrt();
    let angular_speed = vlen(angular);
    #{
        ok: true,
        position: pose.world_position,
        linear_velocity_mps: linear,
        upright_axis_y: up.y,
        ground_speed: ground_speed,
        angular_speed: angular_speed,
        touchdown: get(lander, "touchdown"),
        all_legs_contact: get(lander, "all_legs_contact"),
        leg_contacts: [get(lander, "leg_contact_px"), get(lander, "leg_contact_nx"),
            get(lander, "leg_contact_pz"), get(lander, "leg_contact_nz")],
        landing_contact: get(lander, "landing_contact"),
        any_leg_contact: get(lander, "any_leg_contact"),
        engine_cutoff_contact: get(lander, "engine_cutoff_contact"),
        guidance_throttle: get(gnc, "throttle_cmd"),
        guidance_vertical_command: get(gnc, "vertical_limiter_output"),
        guidance_pid_y: get(gnc, "pid_y_command"),
        altitude_above_target: get(gnc, "altitude_above_target"),
        navigation_position_y: get(gnc, "navigation.nav_pos_y"),
        altimeter_range_m: get(altimeter, "range_m"),
        altimeter_position_y: get(altimeter, "vehicle_position_y"),
        engine_thrust_n: griffin_spec::main_engine_total(propulsion, "thrust_n"),
        engine_vehicle_mass_kg: get(propulsion, "vehicle_mass_kg"),
        horizontal_target_error_m: get(gnc, "horizontal_target_error"),
        desired_tilt_rad: [get(lander, "desired_tilt_x"), get(lander, "desired_tilt_z")],
        requested_torque_nm: [get(lander, "torque_x"), get(lander, "torque_y"),
            get(lander, "torque_z")],
        landing_engine_cutoff: get(gnc, "landing_engine_cutoff"),
        landing_handoff: get(gnc, "landing_handoff")
    }
}

// Stable, source-backed acceptance limits for a fixed-clock landing trial.
// SysML owns the limits; Rhai owns only the observation and verdict.
fn landing_stability_contract() {
    #{
        horizon_s: griffin_spec::landing_stability_horizon_s(),
        touchdown_timeout_s: griffin_spec::landing_phase_timeout_s(),
        sample_every_n_ticks: griffin_spec::landing_stability_sample_every_n_ticks(),
        min_upright_axis_y: griffin_spec::landing_minimum_upright_axis_y(),
        max_ground_speed_mps: griffin_spec::landing_max_ground_speed_mps(),
        max_angular_speed_rad_per_sec: griffin_spec::landing_max_angular_speed_rad_per_sec(),
        max_horizontal_drift_m: griffin_spec::landing_max_horizontal_drift_m(),
        replay_tolerance_m: griffin_spec::landing_replay_tolerance_m(),
        replay_tolerance_upright: griffin_spec::landing_replay_tolerance_upright(),
        replay_tolerance_speed_mps: griffin_spec::landing_replay_tolerance_speed_mps(),
        replay_tolerance_time_s: griffin_spec::landing_replay_tolerance_time_s()
    }
}

// Repeatability metadata is kept with the Twin so a harness cannot silently
// compare different source revisions or a jittered/non-single-thread run.
// The production command supplies the clock controls; this helper reports the
// values that must be held constant and the current SysML source revision.
fn repeatability_contract() {
    let source = query("ValidateSysml", #{path: "twin://" + twin_source_identity()});
    #{
        twin: twin_source_identity(),
        source_revision: if source == () { () } else { source.source_revision },
        scene: "scenes/griffin_1_surface_ops.usda",
        threads: 1,
        jitter: 0.0,
        seed: 6840157149251759617,
        tick_hz: 60.0,
        note: "repeat luncosim test with the same scene revision and controls"
    }
}

// Resolve a route datum from its authored marker.  Route geometry must have a
// single owner: the USD assembly owns the marker pose, while this Twin tool
// owns only the operation order and control limits.  A missing marker is a
// construction error, not permission to carry a duplicate literal.
fn route_marker_target(path) {
    let marker = find_path(path);
    if marker == () || marker < 0 {
        throw("Griffin route marker is missing: " + path);
    }
    let pose = world_pos3(marker);
    if pose == () {
        throw("Griffin route marker pose is unavailable: " + path);
    }
    pose
}

// Validate the static route frame before lowering any drive task. SysML owns
// the ordered marker table and the composed scene owns the marker transforms.
// The task tree is built before the released rover has a live physics pose, so
// its forward frame is evaluated by the route controller during execution.
fn surface_route_preflight() {
    let names = griffin_spec::surface_route_marker_names();
    let expected_x = griffin_spec::surface_route_marker_x();
    let expected_y = griffin_spec::surface_route_marker_y();
    let expected_z = griffin_spec::surface_route_marker_z();
    let findings = [];
    let markers = [];
    let count_ok = names.len() > 0
        && expected_x.len() == names.len()
        && expected_y.len() == names.len()
        && expected_z.len() == names.len();
    if !count_ok {
        findings.push("SysML route marker table has inconsistent cardinality");
        return #{ok: false, findings: findings, markers: markers,
            marker_count: names.len(), forward_alignment: ()};
    }

    let previous = ();
    for index in 0..names.len() {
        let path = "/Griffin1SurfaceOps/" + names[index];
        let marker = find_path(path);
        let actual = if marker == () || marker < 0 { () } else { world_pos3(marker) };
        let expected = vec3(expected_x[index], expected_y[index], expected_z[index]);
        if actual == () {
            findings.push(path + " has no world marker pose");
        } else {
            let valid = actual.x.is_finite() && actual.y.is_finite() && actual.z.is_finite();
            if !valid {
                findings.push(path + " marker pose is non-finite");
            } else {
                if vlen(vsub(actual, expected)) > 0.02 {
                    findings.push(path + " disagrees with its SysML route datum");
                }
                if index > 0 && previous != ()
                    && vlen(vec3(actual.x - previous.x, 0.0, actual.z - previous.z)) < 0.05 {
                    findings.push(path + " is too close to the previous route marker");
                }
            }
        }
        markers.push(#{name: names[index], path: path,
            expected: vec3_array(expected), actual: if actual == () { () } else { vec3_array(actual) }});
        if actual != () { previous = actual; }
    }

    #{ok: findings.len() == 0, findings: findings, markers: markers,
      marker_count: names.len(), rover_pose: (), rover_forward: (),
      forward_alignment: ()}
}

fn route_leg(path, speed, radius, event) {
    let target = route_marker_target(path);
    #{ kind: "drive_to", target: target, guidance_target: target,
       speed: speed, radius: radius, event: event }
}

fn _surface_route_events() {
    ["griffin_ramp_approach_reached", "griffin_ramp_exit_reached",
     "griffin_waypoint_1_reached", "griffin_waypoint_2_reached",
     "griffin_base_site_reached"]
}

/// The explicit Griffin landing-demo route: first cross the top deck to the
/// egress approach, clear the tracks, then reach the survey gates and
/// base site.  The first two legs are a physical egress phase; they are kept
/// separate so the mission can prove surface support before survey torque.
/// Marker poses and command limits are authored in SysML and the scene; they
/// are not duplicated here.  Event labels remain executable verdict vocabulary
/// so structured mission evidence is stable when route numbers change.
fn surface_route() {
    let preflight = surface_route_preflight();
    if preflight.ok != true {
        let findings_text = "";
        for finding in preflight.findings {
            if findings_text != "" { findings_text += "; "; }
            findings_text += finding;
        }
        throw("Griffin surface route preflight failed: " + findings_text);
    }
    let names = griffin_spec::surface_route_marker_names();
    let speeds = griffin_spec::surface_route_throttle_limits();
    let radii = griffin_spec::surface_route_arrival_radius_m();
    let events = _surface_route_events();
    if names.len() == 0 || speeds.len() != names.len()
        || radii.len() != names.len() || events.len() != names.len() {
        throw("Griffin SysML surface route table has inconsistent cardinality");
    }
    let children = [];
    for i in 0..names.len() {
        children.push(route_leg("/Griffin1SurfaceOps/" + names[i],
            speeds[i], radii[i], events[i]));
    }
    // The approach is a milestone on the straight egress lane. Aim at its
    // exit while measuring arrival at the approach, so the skid-steered chassis
    // does not pivot in place toward a nearby deck-edge point.
    children[0].guidance_target = children[1].target;
    // Survey gates are through-points on the authored route, not parking
    // targets. A one-wheelbase lead into the following segment keeps the
    // skid-steer guidance law moving through each arrival circle.
    // FL and RL share a side, so their Z distance is the wheelbase.
    let stations=griffin_spec::rover_wheel_station_z();
    let lead=(stations[0]-stations[1]).abs();
    for i in 2..children.len()-1 {
        let segment=children[i+1].target-children[i].target;
        let distance=vlen(segment);
        children[i].guidance_target=children[i].target
            +segment*(min(lead,distance)/distance);
    }
    #{kind: "sequence", children: children, preflight: preflight}
}



// Cross-check the authored support probe against both public geometry
// providers. `support_contacts` is the runtime's published footprint; the
// per-probe Raycast result says whether Avian has a collider in that interval,
// while TerrainHeight says whether the retained DEM has a surface there. This
// is sampled only when a route verdict is produced, not in the drive loop.
fn support_raycast_evidence(rover, pose, support_contacts) {
    if pose == () || pose.len() != 3 || support_contacts == () {
        return [];
    }
    let rotation = world_rotation_quat(rover);
    if rotation == () { return []; }
    let body = vec3_from(pose);
    let samples = [];
    for contact in support_contacts {
        let local_origin = vec3(contact.probe_origin[0], contact.probe_origin[1], contact.probe_origin[2]);
        let local_direction = vec3(contact.probe_direction[0], contact.probe_direction[1], contact.probe_direction[2]);
        let origin = body + qrot(rotation, local_origin);
        let direction = qrot(rotation, local_direction);
        let physics_hit = raycast(origin, direction, contact.probe_length_m);
        let dem_height = terrain_height(origin.x, origin.z);
        samples.push(#{origin: vec3_array(origin), direction: vec3_array(direction),
            max_distance_m: contact.probe_length_m,
            physics_raycast: physics_hit,
            dem_height_m: dem_height});
    }
    samples
}

// The release adapter leaves FLIP as a live rigid body.  Keep the route gate
// observable and reusable: callers can inspect the same pose/speed values that
// decide when it is safe to apply wheel torque, without adding a second
// physics or grounding implementation.
fn rover_route_settle_report(rover) {
    let pose = world_pos(rover);
    // `speed` is not a reflected component field. Read the generic physics
    // provider instead so this gate observes the same admitted rigid-body
    // state as every other Twin physics acceptance check.
    let physics = query("QueryPhysicsState", #{id: rover});
    let physics_ok = physics != () && physics.ok != false;
    let physics_error = if physics == () {
        "physics query returned no result"
    } else if !physics_ok && physics.error != () {
        physics.error
    } else {
        ""
    };
    let velocity = if !physics_ok || physics.linear_velocity_mps == () {
        ()
    } else {
        physics.linear_velocity_mps
    };
    let speed = if velocity == () || velocity.len() != 3 {
        ()
    } else {
        vlen(velocity)
    };
    let height_limit = griffin_spec::rover_settle_height_limit_m();
    let speed_limit = griffin_spec::rover_settle_speed_limit_mps();
    let terrain_y = if pose == () || pose.len() != 3 {
        ()
    } else {
        terrain_height(pose[0], pose[2])
    };
    let height_above_terrain = if terrain_y == () || pose == () || pose.len() != 3 {
        ()
    } else {
        pose[1] - terrain_y
    };
    let support_count = if !physics_ok || physics.support_contact_count == () {
        ()
    } else {
        physics.support_contact_count
    };
    // Preserve the authored/runtime support footprint in the evidence. The
    // aggregate count alone cannot distinguish a bad station datum from a
    // terrain-raycast/contact problem, while these probe origins make that
    // distinction inspectable in a deterministic verdict.
    let support_contacts = if !physics_ok || physics.support_contacts == () {
        []
    } else {
        physics.support_contacts
    };
    let support_raycast = support_raycast_evidence(rover, pose, support_contacts);
    // `wheel_contacts` is the native per-wheel snapshot: unlike the authored
    // support footprint and the secondary Twin raycast, it identifies the
    // actual Avian collider and the force/compression values used by the
    // mobility realization. Keep it in the settle report so every release or
    // route verdict carries the same typed evidence.
    let wheel_contacts = if !physics_ok || physics.wheel_contacts == () {
        []
    } else {
        physics.wheel_contacts
    };
    let support_sample_tick = if !physics_ok || physics.support_sample_tick == () {
        ()
    } else {
        physics.support_sample_tick
    };
    let now_tick = sim_tick().to_float();
    let support_sample_tick_number = if support_sample_tick == () {
        ()
    } else {
        support_sample_tick.to_float()
    };
    let support_fresh = support_sample_tick_number != ()
        && now_tick >= support_sample_tick_number
        && now_tick - support_sample_tick_number <= 1.0;
    let has_support_contact = support_count != () && support_count.to_float() > 0.0;
    // Release is a ground-stability gate.  FLIP must have authoritative
    // support at the normalized surface datum before wheel torque is enabled;
    // a deck contact is not sufficient because the adapter has already been
    // detached and the rover is otherwise airborne.
    let ok = pose != () && speed != () && height_limit != () && speed_limit != ()
        && has_support_contact
        && support_fresh
        && pose[1] <= height_limit && speed.abs() <= speed_limit;
    #{ok: ok,
      pose: pose, speed: speed, height_limit_m: height_limit,
      speed_limit_mps: speed_limit, support_footprint_count: if !physics_ok { () } else { physics.support_footprint_count },
      support_contact_count: support_count, support_sample_tick: support_sample_tick,
      support_contacts: support_contacts, support_raycast: support_raycast,
      wheel_contacts: wheel_contacts,
      support_fresh: support_fresh, physics_query_ok: physics_ok,
      physics_query_error: physics_error, terrain_height_m: terrain_y,
      height_above_terrain_m: height_above_terrain}
}





fn _named_batch_port(ports, name, direction) {
    _surface_batch_port(ports, name, direction)
}





/// Physical landing status is independent of the automatic guidance handoff.
/// Modelica qualifies landing_contact with four-pad contact, upright attitude,
/// velocity, angular rate and suspension rate; the operator UI uses that fact.
fn landed_status() {
    let lander = find_path("/Griffin1SurfaceOps/Lander");
    if lander == () || lander < 0 { return #{ok: false, landed: false}; }
    let snapshot = read_ports(lander, ["landing_contact"]);
    let port = _named_batch_port(snapshot.ports, "landing_contact", "out");
    if port == () || port.value == () || !port.value.is_finite() {
        return #{ok: false, landed: false};
    }
    #{ok: true, landed: port.value >= 0.999}
}


fn request_rover_release() {
    emit("griffin_rover_release_requested");
    #{ok: true, queued: true, event: "griffin_rover_release_requested"}
}

/// Request a guarded release; the egress controller owns the final dwell and cut.
fn disconnect_tethers() {
    let status=griffin_controls::compact_tether_disconnect_status();
    if status.ok!=true {
        notify_kind("Tethers retained: "+status.reason+".","warning");
        return #{ok:false,error:status.reason};
    }
    emit("griffin_tethers_disconnect_requested");
    #{ok:true,queued:true,event:"griffin_tethers_disconnect_requested"}
}

/// Shared typed HUD action hook. It is also callable through RunRhaiToolHook
/// with `release_rover`, `disconnect_tethers` or `toggle_gnc`.
fn on_hud_action(action) {
    if action == "release_rover" { return request_rover_release(); }
    if action == "disconnect_tethers" { return disconnect_tethers(); }
    if action == "toggle_gnc" { return griffin_controls::toggle_gnc(); }
    #{ok: false, error: "unknown Griffin surface-operation HUD action", action: action}
}






/// Build the native task tree for the short, observable surface route.  Every
/// leg waits on the same horizontal arrival predicate used by nav_command,
/// then emits a named mission edge consumed by the scenario's evidence hook.
/// The route remains data in `surface_route`; this function only lowers it to
/// the reusable Rhai task vocabulary.
// Build one route leg in its own call frame.  Rhai closures capture the local
// scope in which they are created; creating them directly inside the loop that
// owns `steps` also captures the growing task array and eventually exceeds the
// bounded string/value budget.  Keeping the closure frame here makes each
// leaf capture only the rover and this leg's datum, while `surface_route()`
// remains the single source of route geometry.
// Freeze the demo route's horizontal frame at the first egress command.
// All gates share that frame, so a yawed touchdown cannot route FLIP back
// through the lander after leaving the compact egress tracks.
fn landed_surface_route_frame() {
    let lander=find_path("/Griffin1SurfaceOps/Lander");
    let egress=find_path("/Griffin1SurfaceOps/Lander/CompactEgress");
    let axis=qrot(world_rotation_quat(egress),vec3(-1.0,0.0,0.0));
    let horizontal=vec3(axis.x,0.0,axis.z);let length=vlen(horizontal);
    if length<0.001 {throw("Compact egress direction is vertical");}
    let forward=horizontal*(1.0/length);
    #{origin:world_pos3(lander),forward:forward,lateral:vec3(-forward.z,0.0,forward.x)}
}
// Horizontal route datums belong to the frozen egress frame. Their Y
// coordinate must be resolved at the transformed location on the retained DEM.
// Reusing a reference-scene height after yawing the route buries its markers.
fn surface_route_target(target, frame) {
    let point=frame.origin+frame.forward*target.x+frame.lateral*target.z;
    let height=terrain_height(point.x,point.z);
    if height==() || !height.is_finite(){throw("Griffin route has no retained terrain at transformed target");}
    vec3(point.x,height,point.z)
}
fn surface_route_entry_height(point) {
    let lander=find_path("/Griffin1SurfaceOps/Lander");
    let position=world_pos3(lander);let rotation=world_rotation_quat(lander);
    if position==() || rotation==(){throw("Route entry requires the measured lander frame");}
    let height=griffin_spec::visual_payload_adapter_center_y_m()+griffin_spec::visual_payload_adapter_thickness_m()/2.0;
    let origin=position+qrot(rotation,vec3(0.0,height,0.0));
    let normal=qrot(rotation,vec3(0.0,1.0,0.0));
    if abs(normal.y)<0.001{throw("Payload-deck plane cannot support a route entry annotation");}
    origin.y-(normal.x*(point.x-origin.x)+normal.z*(point.z-origin.z))/normal.y
}
// This is the one production presentation plan, also inspected by the gate.
// The entry belongs to the payload walking plane; other gates follow terrain.
// The marker poses are in the active simulation frame.
fn surface_route_presentation_plan(frame) {
    surface_route_presentation_plan(frame, true)
}
fn surface_route_presentation_plan(frame, entry_on_deck) {
    let names=griffin_spec::surface_route_marker_names();
    let x=griffin_spec::surface_route_marker_x();let z=griffin_spec::surface_route_marker_z();
    if griffin_compact_egress::enabled() {
        let stations=griffin_compact_egress::datum("stationsXM");
        let cad=sysml_requirements::model();
        if !sysml_model_is(cad) {throw("Landed route requires the prepared Griffin SysML model");}
        let wheelbase=cad.value("FlipCadRequirements::CadStudy::wheelbaseMm")
          /cad.value("FlipCadRequirements::CadStudy::millimetresPerMetre");
        x[0]=abs(stations[1]);
        x[1]=abs(stations[stations.len()-1])+wheelbase;
    }
    let clearance=griffin_spec::_sysml_attribute("surfaceRouteMarkerClearanceM");
    if clearance==() || !clearance.is_finite() || clearance<=0.0{throw("Route annotation clearance is invalid");}
    let points=[];
    let preview_entry="/Griffin1SurfaceOps/"+names[0];
    let deck_entry="/Griffin1SurfaceOps/Lander/CompactEgress/RouteEntryAnnotation";
    let attached_entry=entry_on_deck && griffin_compact_egress::enabled();
    let preview=find_path(preview_entry);
    if preview<0 {throw("Route entry is unavailable: "+preview_entry);}
    for i in 0..names.len(){
        let path=if i==0 && attached_entry {deck_entry}else{"/Griffin1SurfaceOps/"+names[i]};
        let entity=find_path(path);
        if entity<0 {throw("Route marker is unavailable: "+path);}
        let point=surface_route_target(vec3(x[i],0.0,z[i]),frame);let terrain=point.y;
        if i==0 && entry_on_deck{point=vec3(point.x,max(terrain,surface_route_entry_height(point)),point.z);}
        point=vec3(point.x,point.y+clearance,point.z);
        let expected=point;
        if i==0 && attached_entry {
            let lander=find_path("/Griffin1SurfaceOps/Lander");
            let deck_y=griffin_spec::visual_payload_adapter_center_y_m()
                +griffin_spec::visual_payload_adapter_thickness_m()/2.0+clearance;
            expected=world_pos3(lander)+qrot(world_rotation_quat(lander),vec3(x[0],deck_y,z[0]));
            point=world_pos3(entity);
        }
        points.push(#{path:path,entity:entity,move_marker:!(i==0 && attached_entry),
            position_m:vec3_array(point),expected_position_m:vec3_array(expected),terrain_y_m:terrain,
            clearance_m:point.y-terrain,surface:if i==0 && entry_on_deck{"payload_deck"}else{"terrain"}});
    }
    #{entry:preview,attached_entry:attached_entry,points:points}
}
fn apply_surface_route_presentation(plan) {
    for point in plan.points {
        if point.move_marker {
            let result=cmd("MoveEntity",#{entity_id:point.entity,translation:point.position_m,intent:"Interactive"});
            if result.status!="applied" {throw("Cannot position "+point.path+": "+result);}
        }
    }
    let visibility=if plan.attached_entry {#{Bool:#{value:false}}}else{"Clear"};
    let shown=cmd("SetSceneView",#{batches:[#{target:plan.entry,writes:[#{property:"visibility",value:visibility}]}]});
    if shown.status!="applied" {throw("Cannot present route entry: "+shown);}
    shown
}
fn present_surface_route(frame) {
    apply_surface_route_presentation(surface_route_presentation_plan(frame))
}

// Before landing, the reference route is a terrain-supported mission preview.
// Egress replaces it with the frozen landed egress frame and deck entry.
fn present_descent_surface_route() {
    let root=find_path("/Griffin1SurfaceOps");
    let position=world_pos3(root);let rotation=world_rotation_quat(root);
    if position==() || rotation==(){throw("Descent route reference frame unavailable");}
    let forward=qrot(rotation,vec3(1.0,0.0,0.0));
    let lateral=qrot(rotation,vec3(0.0,0.0,1.0));
    let plan=surface_route_presentation_plan(#{origin:position,forward:forward,lateral:lateral},false);
    apply_surface_route_presentation(plan);
    plan
}




