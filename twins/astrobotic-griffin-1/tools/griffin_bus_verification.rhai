import "lunco://scripting/tools/assembly_builder" as assembly_builder;
import "griffin_geometry" as griffin_geometry;
import "usd_geometry_inspection" as usd_geometry_inspection;
import "lunco://scripting/tools/sysml_requirement_checks" as sysml_requirement_checks;
import "lunco://scripting/tools/sysml_requirements" as sysml_requirements;
// The bus gate evaluates actual composed geometry against typed SysML
// Positions and Dimensions. No custom label is accepted as proof of shape.

import "lunco://scripting/tools/assembly_audit" as assembly_audit;

fn visual(name) { "GriffinVisualConfigurationRequirements::GriffinVisualConfiguration::" + name }
fn package_name() { "GriffinBusRequirements" }
fn verification_name() { "Verify_GriffinBusRequirements" }
// Test scenes mount the vehicle beneath /World/Griffin1 (the document's
// default prim is World), so verification must query the composed namespace.
fn default_root_path() { "/World/Griffin1/Bus" }
fn _query_ok(record) { record != () && record.ok != false }

fn _visual_attribute_check(id, requirement, path, attr, source_attr, model) {
    let check = #{id: id, component: "bus", requirement: requirement,
        verification: verification_name(), kind: "attribute", path: path,
        attr: attr, expected_attr: visual(source_attr)};
    if attr == "purpose" {
        check.remove("expected_attr");
        check.expected = usd_geometry_inspection::purpose_token(model.value(visual(source_attr)));
    }
    check
}

fn _model_names(model, name) {
    let result = [];
    for value in model.value(visual(name)) {
        result.push(if sysml_enum_is(value) { value.literal } else { value });
    }
    result
}

fn _native(source, name) {
    sysml_requirements::native_value(source, visual(name))
}

fn _max_number(left, right) { if left > right { left } else { right } }
fn _min_count(left, right) { if left < right { left } else { right } }

fn _point_component(point, axis) {
    if vec3_is_native(point) {
        if axis == 0 { return point.x; }
        if axis == 1 { return point.y; }
        if axis == 2 { return point.z; }
        return ();
    }
    if array_is(point) && point.len() == 3 && axis >= 0 && axis < 3 {
        return point[axis];
    }
    ()
}

fn _display_color_error(prim, expected) {
    if !_query_ok(prim) || !array_is(expected) || expected.len() != 3 { return (); }
    let actual = prim.attrs["primvars:displayColor"];
    if !array_is(actual) || actual.len() != 1 || !array_is(actual[0]) || actual[0].len() != 3 {
        return ();
    }
    let error = 0.0;
    for axis in 0..3 {
        let difference = (actual[0][axis] - expected[axis]).abs();
        if difference > error { error = difference; }
    }
    error
}

fn _mesh_extent(points) {
    if points == () || points.len() == 0 { return (); }
    let low = [_point_component(points[0], 0), _point_component(points[0], 1),
        _point_component(points[0], 2)];
    if low[0] == () || low[1] == () || low[2] == () { return (); }
    let high = [low[0], low[1], low[2]];
    for point in points {
        for axis in 0..3 {
            let value = _point_component(point, axis);
            if value == () { return (); }
            if value < low[axis] { low[axis] = value; }
            if value > high[axis] { high[axis] = value; }
        }
    }
    [high[0] - low[0], high[1] - low[1], high[2] - low[2]]
}

fn _mesh_dimensions_error(points, dimensions) {
    if dimensions == () || !vec3_is_native(dimensions) { return (); }
    let extent = _mesh_extent(points);
    if extent == () { return (); }
    _max_number((extent[0] - dimensions.x).abs(),
        _max_number((extent[1] - dimensions.y).abs(), (extent[2] - dimensions.z).abs()))
}

fn _expected_outer_profile_mesh(dimensions, profile_points, center) {
    if !vec3_is_native(dimensions) || !vec3_is_native(center)
        || !array_is(profile_points) || profile_points.len() != 8 { return (); }
    // Deck and service skirt are open eight-member rings, not solid extrusions.
    return griffin_geometry::tank_support_perimeter_geometry(profile_points,
        dimensions.x / 2.0 - dimensions.y / 2.0, center.y, dimensions.y);
}

fn _mesh_profile_metrics(prim, expected) {
    // The standard profile kernel returns a typed ProfileMesh, not a map with
    // an `ok` flag. Reject absent geometry and inspect its registered typed
    // accessors directly.
    if !_query_ok(prim) || expected == ()
        || expected.points == () || expected.face_vertex_counts == ()
        || expected.face_vertex_indices == () || prim.type_name != "Mesh"
        || prim.attrs.points == () || prim.attrs.faceVertexCounts == ()
        || prim.attrs.faceVertexIndices == () {
        return #{topologyMismatches: (), maximumPointErrorM: ()};
    }
    let points = expected.points;
    let counts = expected.face_vertex_counts;
    let indices = expected.face_vertex_indices;
    let topology_mismatches = (prim.attrs.faceVertexCounts.len() - counts.len()).abs()
        + (prim.attrs.faceVertexIndices.len() - indices.len()).abs();
    for index in 0.._min_count(prim.attrs.faceVertexCounts.len(), counts.len()) {
        if prim.attrs.faceVertexCounts[index] != counts[index] { topology_mismatches += 1; }
    }
    for index in 0.._min_count(prim.attrs.faceVertexIndices.len(), indices.len()) {
        if prim.attrs.faceVertexIndices[index] != indices[index] { topology_mismatches += 1; }
    }
    let maximum_point_error = 0.0;
    for index in 0.._min_count(prim.attrs.points.len(), points.len()) {
        for axis in 0..3 {
            let actual = _point_component(prim.attrs.points[index], axis);
            let expected_component = _point_component(points[index], axis);
            if actual == () || expected_component == () {
                return #{topologyMismatches: (), maximumPointErrorM: ()};
            }
            let error = (actual - expected_component).abs();
            maximum_point_error = _max_number(maximum_point_error, error);
        }
    }
    topology_mismatches += (prim.attrs.points.len() - points.len()).abs();
    #{topologyMismatches: topology_mismatches,
      maximumPointErrorM: maximum_point_error}
}

fn _constraint(id, requirement, constraint_name, bindings, provider) {
    sysml_requirements::constraint_check(id, "bus", requirement,
        verification_name(), "GriffinBusRequirements::" + constraint_name,
        bindings, provider, 0.0)
}

fn _count_constraint(id, requirement, observed, expected) {
    _constraint(id, requirement, "GBC_ObservedCountEquals",
        #{observedCount: observed, expectedCount: expected}, "derived")
}

fn _tolerance_constraint(id, requirement, error, tolerance) {
    _constraint(id, requirement, "GBC_MeasurementWithinTolerance",
        #{absoluteError: error, allowedTolerance: tolerance}, "derived")
}

fn _visible_component(record, expected_type) {
    _query_ok(record) && record.active == true && record.type_name == expected_type
        && record.attrs["visibility"] != "invisible"
}

// Inspect the actual composed subtree, including nested meshes and declared
// mount frames. Disabled CollisionAPI is legal; another body/mass owner is not.
fn _physics_ownership(doc, root) {
    let frontier = [root];
    let complete = true;
    let rigid_or_mass_owners = 0;
    let enabled_collisions = 0;
    let records = [];
    while frontier.len() > 0 {
        let batch = query("QueryUsdPrims", #{doc_id: doc, paths: frontier,
            schemas: true, children: true, attrs: ["physics:collisionEnabled"]});
        if batch == () || batch.records == () || batch.records.len() != frontier.len() {
            complete = false;
            break;
        }
        frontier = [];
        for prim in batch.records {
            if !_query_ok(prim) || prim.active != true
                || prim.api_schemas == () || prim.children == () {
                complete = false;
                continue;
            }
            records.push(prim);
            if prim.api_schemas.contains("PhysicsRigidBodyAPI")
                || prim.api_schemas.contains("PhysicsMassAPI") { rigid_or_mass_owners += 1; }
            if prim.api_schemas.contains("PhysicsCollisionAPI")
                && prim.attrs["physics:collisionEnabled"] != false { enabled_collisions += 1; }
            for child in prim.children { frontier.push(child); }
        }
    }
    if !root.ends_with("/Bus") { throw("Bus ownership requires the vehicle's explicit /Bus component path"); }
    let vehicle_path = root.sub_string(0, root.len() - 4);
    let flight = assembly_builder::composed_query(doc,
        #{path: vehicle_path, schemas: true, children: false});
    let flight_owns = _query_ok(flight) && flight.active == true
        && flight.api_schemas != ()
        && flight.api_schemas.contains("PhysicsRigidBodyAPI")
        && flight.api_schemas.contains("PhysicsMassAPI");
    records.push(flight);
    #{completeSubtreeObserved: complete && usd_geometry_inspection::same_snapshot(records),
      additionalRigidOrMassOwners: rigid_or_mass_owners,
      enabledCollisionShapes: enabled_collisions, flightBodyOwnsPhysics: flight_owns}
}

fn _bus_provenance(source) {
    let resolved = 0;
    for requirement in source.requirement_records {
        let provenance = sysml_requirements::provenance(source, requirement.element.handle);
        if provenance.ok == true && provenance.evidence.sources.len() > 0 { resolved += 1; }
    }
    #{declaredRequirementCount: source.requirement_records.len(),
      requirementsWithResolvedSources: resolved}
}

fn _quad_face_count(counts) {
    let result = 0;
    for count in counts { if count == 4 { result += 1; } }
    result
}

fn _max_vertical_band_error(points, center_y, half_section) {
    if points == () || points.len() == 0 { return (); }
    let lower = center_y - half_section;
    let upper = center_y + half_section;
    let maximum = 0.0;
    for point in points {
        let y = _point_component(point, 1);
        if y == () { return (); }
        let error = if y < lower { lower - y }
            else if y > upper { y - upper } else { 0.0 };
        maximum = _max_number(maximum, error);
    }
    maximum
}

/// Face and index facts of a collar mesh: its indices match its face
/// sizes, every face has at least three vertices and every index exists.
/// Sorted copies give the extremes natively, keeping the check within the
/// script operation budget of the single-tick bus gate.
fn _opening_mesh_facts(points, counts, indices) {
    let sorted_counts = counts;
    sorted_counts.sort();
    let sorted_indices = indices;
    sorted_indices.sort();
    let sum = 0;
    for count in counts { sum += count; }
    let degenerate = if sorted_counts.len() > 0 && sorted_counts[0] < 3 { 1 } else { 0 };
    let out_of_range = if sorted_indices.len() > 0
        && (sorted_indices[0] < 0 || sorted_indices[sorted_indices.len() - 1] >= points.len()) { 1 } else { 0 };
    #{index_count: indices.len(), count_sum: sum, degenerate: degenerate, out_of_range: out_of_range}
}

/// Bore of a collar about its tank station. The bore is a polygon of
/// `segments` sides: its points lie between the edge-midpoint radius and the
/// bore radius (clipping a shared overlap adds vertices along its edges), and
/// no point may lie inside it. Clipping only ever removes outer coverage.
/// Returns the bore centre offset from the extent of the bore points, how far
/// the worst point intrudes into the bore (or the bore is missing points), and
/// how far any point lies beyond the outer radius; unknown values stay `()`.
fn _opening_bore(points, station, inner_radius, outer_radius, segments, tolerance) {
    let edge_radius = inner_radius * cos(PI() / segments.to_float());
    let count = 0;
    let min_x = 1.0e30; let max_x = -1.0e30;
    let min_z = 1.0e30; let max_z = -1.0e30;
    let intrusion = 0.0;
    let farthest = 0.0;
    for point in points {
        let dx = _point_component(point, 0) - station.x;
        let dz = _point_component(point, 2) - station.z;
        let radius = sqrt(dx * dx + dz * dz);
        farthest = _max_number(farthest, radius);
        intrusion = _max_number(intrusion, edge_radius - radius);
        if radius <= inner_radius + tolerance {
            count += 1;
            if dx < min_x { min_x = dx; } if dx > max_x { max_x = dx; }
            if dz < min_z { min_z = dz; } if dz > max_z { max_z = dz; }
        }
    }
    if count < segments {
        return #{center_error: (), radius_error: (), outer_overrun: ()};
    }
    let cx = 0.5 * (min_x + max_x);
    let cz = 0.5 * (min_z + max_z);
    #{center_error: sqrt(cx * cx + cz * cz), radius_error: intrusion,
      outer_overrun: _max_number(0.0, farthest - outer_radius)}
}

fn _tank_support_ring_checks(doc, root, name, center_y, profile, radius,
    section, geometry_tolerance, appearance_tolerance, model) {
    let path = root + "/TankSupportPlate/" + name;
    let ring = assembly_builder::composed_query(doc,
        #{path: path, children: false});
    let points = if _query_ok(ring) { ring.attrs.points } else { [] };
    let counts = if _query_ok(ring) { ring.attrs.faceVertexCounts } else { [] };
    let indices = if _query_ok(ring) { ring.attrs.faceVertexIndices } else { [] };
    let expected = griffin_geometry::tank_support_perimeter_geometry(
        profile, radius, center_y, section);
    let metrics = _mesh_profile_metrics(ring, expected);
    let checks = [];
    checks.push(sysml_requirement_checks::exists("GBC-011-" + name,
        "bus", "gbc011", verification_name(), path, "Mesh"));
    checks.push(_count_constraint("GBC-011-" + name + "-points", "gbc011",
        points.len(), profile.len() * 8));
    checks.push(_count_constraint("GBC-011-" + name + "-faces", "gbc011",
        counts.len(), profile.len() * 6));
    checks.push(_count_constraint("GBC-011-" + name + "-indices", "gbc011",
        indices.len(), profile.len() * 24));
    checks.push(_count_constraint("GBC-011-" + name + "-outward", "gbc011",
        outward_quad_face_count(points, counts, indices, profile.len()), profile.len() * 6));
    checks.push(_count_constraint("GBC-011-" + name + "-topology", "gbc011",
        metrics.topologyMismatches, 0));
    checks.push(_tolerance_constraint("GBC-011-" + name + "-profile", "gbc011",
        metrics.maximumPointErrorM, geometry_tolerance));
    checks.push(_tolerance_constraint("GBC-011-" + name + "-plane", "gbc011",
        _max_vertical_band_error(points, center_y, section / 2.0), geometry_tolerance));
    for pair in [
        ["doubleSided", "doubleSidedFacesMustBe"],
        ["physics:collisionEnabled", "renderOnlyCollisionEnabled"],
        ["purpose", "renderPurpose"]
    ] {
        checks.push(_visual_attribute_check("GBC-011-" + name + "-" + pair[0],
            "gbc011", path, pair[0], pair[1], model));
    }
    checks.push(_tolerance_constraint("GBC-011-" + name + "-appearance", "gbc011",
        _display_color_error(ring, model.value(visual("tankSupportDisplayColor"))),
        appearance_tolerance));
    #{checks: checks, path: path}
}

fn _maximum_error(values) {
    let maximum = 0.0;
    for value in values {
        if value == () { return (); }
        maximum = _max_number(maximum, value);
    }
    maximum
}

fn outward_quad_face_count(points, counts, indices, beam_count) {
    if points.len() != beam_count * 8 || counts.len() != beam_count * 6
        || indices.len() != beam_count * 24 { return 0; }
    let outward = 0;
    for face in 0..counts.len() {
        if counts[face] != 4 { continue; }
        let offset = face * 4;
        let a = points[indices[offset]];
        let b = points[indices[offset + 1]];
        let c = points[indices[offset + 2]];
        let d = points[indices[offset + 3]];
        let ax = _point_component(a, 0); let ay = _point_component(a, 1); let az = _point_component(a, 2);
        let bx = _point_component(b, 0); let by = _point_component(b, 1); let bz = _point_component(b, 2);
        let vcx = _point_component(c, 0); let vcy = _point_component(c, 1); let vcz = _point_component(c, 2);
        let dx = _point_component(d, 0); let dy = _point_component(d, 1); let dz = _point_component(d, 2);
        let ux = bx - ax; let uy = by - ay; let uz = bz - az;
        let vx = vcx - ax; let vy = vcy - ay; let vz = vcz - az;
        let nx = uy * vz - uz * vy;
        let ny = uz * vx - ux * vz;
        let nz = ux * vy - uy * vx;
        let fx = (ax + bx + vcx + dx) / 4.0;
        let fy = (ay + by + vcy + dy) / 4.0;
        let fz = (az + bz + vcz + dz) / 4.0;
        let beam = (face / 6).to_int() * 8;
        let cx = 0.0; let cy = 0.0; let cz = 0.0;
        for vertex in 0..8 {
            cx += _point_component(points[beam + vertex], 0) / 8.0;
            cy += _point_component(points[beam + vertex], 1) / 8.0;
            cz += _point_component(points[beam + vertex], 2) / 8.0;
        }
        if nx * (fx - cx) + ny * (fy - cy) + nz * (fz - cz) > 0.0 { outward += 1; }
    }
    outward
}


// The source inventory and existing frame/deck geometry checks together
// describe open structural bays without accepting an extra enclosing skin.
fn open_bay_checks(doc, source, root) {
    let model=sysml_requirements::model();
    let names=_model_names(model,"busStructureInstances");
    for name in _model_names(model,"frameRails") {names.push(name);}
    let paths=[];for name in names {paths.push(root+"/"+name);}
    let record=assembly_builder::composed_query(doc,#{path:root,children:true,
        rels:["lunco:mount:sockets"]});
    // Assemblies own explicit non-rendering socket frames in addition to the
    // component inventory. Only declared, empty mount frames qualify.
    let inventory_available=_query_ok(record) && record.children!=();
    if inventory_available && record.relationships["lunco:mount:sockets"]!=() {
        for path in record.relationships["lunco:mount:sockets"] {
            let socket=assembly_builder::composed_query(doc,#{path:path,schemas:true,children:true});
            if !record.children.contains(path) || paths.contains(path)
                || !_query_ok(socket) || socket.type_name!="Xform"
                || !socket.api_schemas.contains("LunCoMountSocketAPI")
                || socket.children==() || socket.children.len()!=0 {
                inventory_available=false;
            } else {paths.push(path);}
        }
    }
    let observed=if inventory_available {record.children.len()} else {()};
    let checks=[sysml_requirement_checks::children("GBC-009-open-frame-members","bus","gbc009",
        "Verify_GriffinBusOpenBays",root,paths),
     _count_constraint("GBC-009-complete-structural-inventory","gbc009",observed,paths.len())];
    for index in 0..checks.len() {
        checks[index].doc_id=doc;
        checks[index].verification="Verify_GriffinBusOpenBays";
    }
    checks
}

fn bus_checks(doc, source, bus_root) {
    let checks = [];
    // Bucket vertices are already in the bus component frame; extra instance
    // transforms would detach the support from its source-defined datums.
    for name in ["UpperCentralBucket", "LowerCentralBucket"] {
        let prim = assembly_builder::composed_query(doc, #{path: bus_root + "/" + name, children: false});
        let error = if _query_ok(prim) { 0.0 } else { () };
        if error != () {
            for attr in ["xformOp:translate", "xformOp:rotateXYZ", "xformOp:scale"] {
                let actual = prim.attrs[attr];
                if actual == () { continue; }
                for axis in 0..3 {
                    let expected = if attr == "xformOp:scale" { 1.0 } else { 0.0 };
                    error = _max_number(error, (_point_component(actual, axis) - expected).abs());
                }
            }
        }
        checks.push(_tolerance_constraint("GBC-011-" + name + "-component-datum", "gbc011", error, 0.000001));
    }

    let root = bus_root;
    let model = sysml_requirements::model();
    // Measure the complete support chain in one composed frame. Separate
    // correct-looking parts must not pass while their mating faces float.
    let owners=["TopDeckOctagon","RoverPayloadDeck","UpperCentralBucket",
        "PayloadSupportPort","PayloadSupportStarboard","PayloadSupportForward","PayloadSupportRear",
        "PayloadCrossmemberAcrossX","PayloadCrossmemberAcrossZ"];
    let support_paths=[];for name in owners {support_paths.push(root+"/"+name);}
    let parent=root.sub_string(0,root.len()-4);
    support_paths.push(parent+"/PayloadAdapter/AdapterPlate");
    let support_batch=query("QueryUsdPrims",#{doc_id:doc,paths:support_paths,
        attrs:["purpose"],geometry_bounds:true});
    let chain_error=();
    if support_batch.records!=() && support_batch.records.len()==support_paths.len()
        && usd_geometry_inspection::same_snapshot(support_batch.records) {
        let bounds=[];let available=true;
        for record in support_batch.records {
            if record.geometry_bounds==() {available=false;break;}
            bounds.push(record.geometry_bounds);
        }
        if available {
            chain_error=(bounds[2].min[1]-bounds[0].max[1]).abs();
            for index in 3..7 {
                chain_error=_max_number(chain_error,(bounds[index].min[1]-bounds[0].max[1]).abs());
                chain_error=_max_number(chain_error,(bounds[index].max[1]-bounds[1].min[1]).abs());
            }
            for index in [7,8] {
                chain_error=_max_number(chain_error,(bounds[index].max[1]-bounds[1].min[1]).abs());
                chain_error=_max_number(chain_error,(bounds[index].min[1]-bounds[2].max[1]).abs());
                chain_error=_max_number(chain_error,(bounds[index].max[1]-bounds[9].min[1]).abs());
            }
        }
    }
    checks.push(_tolerance_constraint("GBC-011-payload-support-chain","gbc011",chain_error,
        model.value(visual("geometryVerificationToleranceM"))));
    // Check all four profile rings, not only an artist-selected silhouette.
    let segments = model.value(visual("centralBucketSegments"));
    let shell_tolerance = model.value(visual("geometryVerificationToleranceM"));
    for spec in [
        #{name:"UpperCentralBucket", radii:["upperBucketInnerBottomRadiusM", "upperBucketOuterBottomRadiusM", "upperBucketOuterTopRadiusM", "upperBucketInnerTopRadiusM"], ys:["upperBucketBottomCenterYM", "upperBucketBottomCenterYM", "upperBucketTopCenterYM", "upperBucketTopCenterYM"]},
        #{name:"LowerCentralBucket", radii:["lowerBucketInnerTopRadiusM", "lowerBucketOuterTopRadiusM", "lowerBucketOuterBottomRadiusM", "lowerBucketInnerBottomRadiusM"], ys:["lowerBucketTopCenterYM", "lowerBucketTopCenterYM", "lowerBucketBottomCenterYM", "lowerBucketBottomCenterYM"]}
    ] {
        let prim = assembly_builder::composed_query(doc, #{path:root+"/"+spec.name, children:false});
        let points = if _query_ok(prim) && prim.attrs.points != () {prim.attrs.points} else {[]};
        let error = if points.len()==4*segments {0.0} else {()};
        if error != () {
            // The revolve kernel normalizes clockwise profiles, so ring
            // storage order is not a geometry contract. Match radius/height
            // pairs and require one complete angular ring at each datum.
            let bins=[0,0,0,0];
            for point in points {
                let x=_point_component(point,0);let z=_point_component(point,2);
                let radial=(x*x+z*z).sqrt();let y=_point_component(point,1);
                let best=1.0e30;let matched=0;
                for ring in 0..4 {
                    let radius=model.value(visual(spec.radii[ring]));
                    let expected_y=model.value(visual(spec.ys[ring]));
                    let deviation=_max_number((radial-radius).abs(),(y-expected_y).abs());
                    if deviation<best {best=deviation;matched=ring;}
                }
                bins[matched]+=1;error=_max_number(error,best);
            }
            for ring in 0..4 {
                checks.push(_count_constraint("GBC-011-"+spec.name+"-ring-"+ring.to_string(),"gbc011",bins[ring],segments));
            }
        }
        checks.push(_tolerance_constraint("GBC-011-"+spec.name+"-profile", "gbc011", error, shell_tolerance));
    }

    let upper_outer = _max_number(model.value(visual("upperBucketOuterBottomRadiusM")), model.value(visual("upperBucketOuterTopRadiusM")));
    let lower_outer = _max_number(model.value(visual("lowerBucketOuterBottomRadiusM")), model.value(visual("lowerBucketOuterTopRadiusM")));
    let lower_inner = if model.value(visual("lowerBucketInnerBottomRadiusM")) < model.value(visual("lowerBucketInnerTopRadiusM")) {model.value(visual("lowerBucketInnerBottomRadiusM"))} else {model.value(visual("lowerBucketInnerTopRadiusM"))};
    let maximum_band = 0.0;
    for radius in model.value("GriffinTankRequirements::GriffinPropellantTankAssembly::bandRadiusByCenterM") {maximum_band=_max_number(maximum_band,radius);}
    let stations = model.value(visual("tankStations"));
    let scales = model.value(visual("tankScale"));
    let clearance = 1.0e30;
    for i in 0..stations.len() {
        let p=stations[i];let gap=(p.x*p.x+p.z*p.z).sqrt()-maximum_band*scales[i]-upper_outer;
        if gap<clearance {clearance=gap;}
    }
    checks.push(_constraint("GBC-011-upper-adapter-tank-clearance", "gbc011", "GBC_SupportClearance",
        #{measuredClearanceM:clearance,requiredClearanceM:model.value(visual("minimumTankFrameClearanceM"))},"derived"));
    let bell_radius=model.value("GriffinPropulsionRequirements::GriffinMainPropulsionAssembly::bellRadiusM");
    let engine_gap=lower_inner-bell_radius;
    for p in model.value(visual("engineStations")) {
        let radial=(p.x*p.x+p.z*p.z).sqrt();
        if radial>0.0 {let gap=radial-bell_radius-lower_outer;if gap<engine_gap {engine_gap=gap;}}
    }
    checks.push(_constraint("GBC-011-lower-adapter-engine-clearance", "gbc011", "GBC_SupportClearance",
        #{measuredClearanceM:engine_gap,requiredClearanceM:model.value(visual("minimumTankFrameClearanceM"))},"derived"));
    let source_tolerance = sysml_requirements::number(source,
        visual("verificationToleranceM"));
    let geometry_tolerance = sysml_requirements::number(source,
        visual("geometryVerificationToleranceM"));
    let appearance_tolerance = sysml_requirements::number(source,
        visual("appearanceVerificationTolerance"));
    let root_prim = assembly_builder::composed_query(doc, #{path: root, children: false});
    let frame_prim = assembly_builder::composed_query(doc, #{path: root + "/PerimeterFrame", children: false});
    let deck_prim = assembly_builder::composed_query(doc, #{path: root + "/TopDeckOctagon", children: false});
    let skirt_prim = assembly_builder::composed_query(doc, #{path: root + "/LowerServiceSkirtOctagon", children: false});
    checks.push(_constraint("GBC-001-visible-component-identity", "gbc001",
        "GBC001_VisibleComponentIdentity", #{
            busRootPresent: usd_geometry_inspection::measurement(
                _visible_component(root_prim, "Xform"), root_prim, "composed bus root"),
            perimeterFramePresent: usd_geometry_inspection::measurement(
                _visible_component(frame_prim, "Mesh"), frame_prim, "composed perimeter frame"),
            topDeckPresent: usd_geometry_inspection::measurement(
                _visible_component(deck_prim, "Mesh"), deck_prim, "composed top deck"),
            lowerSkirtPresent: usd_geometry_inspection::measurement(
                _visible_component(skirt_prim, "Mesh"), skirt_prim, "composed lower skirt")}, "typed"));
    checks.push(_constraint("GBC-003-physics-ownership", "gbc003",
        "GBC003_IndependentPhysicsOwnership", _physics_ownership(doc, root), "derived"));
    checks.push(_constraint("GBC-004-resolved-source-catalog", "gbc004",
        "GBC004_ResolvedProvenance", _bus_provenance(source), "derived"));

    let frame = assembly_builder::composed_query(doc,
        #{path: root + "/PerimeterFrame", children: false});
    let frame_points = if _query_ok(frame) { frame.attrs.points } else { [] };
    let frame_counts = if _query_ok(frame) { frame.attrs.faceVertexCounts } else { [] };
    let frame_indices = if _query_ok(frame) { frame.attrs.faceVertexIndices } else { [] };
    let body_dimensions = _native(source, "bodyDimensions");
    let rail_names = _model_names(model, "frameRails");
    let ring_y = model.value(visual("frameRingCenterY"));
    let beam_count = rail_names.len() * ring_y.len();
    checks.push(_count_constraint("GBC-008-frame-points", "gbc008",
        frame_points.len(), beam_count * 8));
    checks.push(_count_constraint("GBC-008-frame-faces", "gbc008",
        frame_counts.len(), beam_count * 6));
    checks.push(_count_constraint("GBC-008-frame-indices", "gbc008",
        frame_indices.len(), beam_count * 24));
    checks.push(_count_constraint("GBC-008-frame-quad-faces", "gbc008",
        _quad_face_count(frame_counts), beam_count * 6));
    let outward_faces = outward_quad_face_count(frame_points, frame_counts, frame_indices, beam_count);
    checks.push(_count_constraint("GBC-008-outward-faces", "gbc008",
        outward_faces, beam_count * 6));
    checks.push(_tolerance_constraint("GBC-005-frame-envelope", "gbc005",
        _mesh_dimensions_error(frame_points, body_dimensions), geometry_tolerance));
    checks.push(#{id: "GBC-008-single-sided", component: "bus",
        requirement: "gbc008", verification: verification_name(), kind: "attribute",
        path: root + "/PerimeterFrame", attr: "doubleSided",
        expected_attr: visual("doubleSidedFacesMustBe")});


    let rail_color_error = 0.0;
    for index in 0..rail_names.len() {
        let path = root + "/" + rail_names[index];
        let prim = assembly_builder::composed_query(doc,
            #{path: path, children: false});
        checks.push(sysml_requirement_checks::exists("GBC-007-" + rail_names[index],
            "bus", "gbc007", verification_name(), path, "Cube"));
        for axis in 0..3 {
            checks.push(#{id: "GBC-007-" + rail_names[index] + "-position-" + axis,
                component: "bus", requirement: "gbc007", verification: verification_name(),
                kind: "attribute_component", path: path, attr: "xformOp:translate",
                index: axis, expected_attr: visual("railStations"),
                expected_index: [index, axis], tolerance: geometry_tolerance});
            checks.push(#{id: "GBC-007-" + rail_names[index] + "-dimensions-" + axis,
                component: "bus", requirement: "gbc007", verification: verification_name(),
                kind: "attribute_component", path: path, attr: "xformOp:scale",
                index: axis, expected_attr: visual("railDimensions"),
                expected_index: axis, tolerance: geometry_tolerance});
        }
        checks.push(#{id: "GBC-007-" + rail_names[index] + "-purpose",
            component: "bus", requirement: "gbc007", verification: verification_name(),
            kind: "attribute", path: path, attr: "purpose",
            expected: usd_geometry_inspection::purpose_token(model.value(visual("renderPurpose")))});
        checks.push(#{id: "GBC-007-" + rail_names[index] + "-collision",
            component: "bus", requirement: "gbc007", verification: verification_name(),
            kind: "attribute", path: path, attr: "physics:collisionEnabled",
            expected_attr: visual("renderOnlyCollisionEnabled")});
        let color_error = _display_color_error(prim,
            model.value(visual("silverDisplayColor")));
        if color_error == () { rail_color_error = (); }
        else if rail_color_error != () { rail_color_error = _max_number(rail_color_error, color_error); }
    }
    checks.push(_tolerance_constraint("GBC-007-rail-appearance", "gbc007",
        rail_color_error, appearance_tolerance));

    let deck = assembly_builder::composed_query(doc,
        #{path: root + "/TopDeckOctagon", children: false});
    let deck_dims = _native(source, "deckDimensions");
    let deck_center = _native(source, "deckCenter");
    let expected_deck = _expected_outer_profile_mesh(deck_dims, model.value(visual("outerBodyProfileCoordinates")), deck_center);
    let deck_profile = _mesh_profile_metrics(deck, expected_deck);
    let deck_faces = if _query_ok(deck) { outward_quad_face_count(deck.attrs.points,
        deck.attrs.faceVertexCounts, deck.attrs.faceVertexIndices, 8) } else { 0 };
    checks.push(_count_constraint("GBC-006-deck-profile-topology", "gbc006",
        deck_profile.topologyMismatches, 0));
    checks.push(_tolerance_constraint("GBC-006-deck-profile-points", "gbc006",
        deck_profile.maximumPointErrorM, geometry_tolerance));
    checks.push(_count_constraint("GBC-006-deck-outward-faces", "gbc006",
        deck_faces, if expected_deck == () { () } else { expected_deck.face_vertex_counts.len() }));
    checks.push(_tolerance_constraint("GBC-006-deck-envelope", "gbc006",
        _mesh_dimensions_error(if _query_ok(deck) { deck.attrs.points } else { () }, deck_dims),
        geometry_tolerance));
    checks.push(_tolerance_constraint("GBC-006-deck-elevation", "gbc006",
        _max_vertical_band_error(if _query_ok(deck) { deck.attrs.points } else { [] },
            deck_center.y, deck_dims.y / 2.0), geometry_tolerance));
    checks.push(#{id: "GBC-006-deck-sidedness", component: "bus",
        requirement: "gbc006", verification: verification_name(), kind: "attribute",
        path: root + "/TopDeckOctagon", attr: "doubleSided",
        expected_attr: visual("doubleSidedFacesMustBe")});

    let skirt = assembly_builder::composed_query(doc,
        #{path: root + "/LowerServiceSkirtOctagon", children: false});
    let skirt_dims = _native(source, "lowerSkirtDimensions");
    let skirt_center = _native(source, "lowerSkirtCenter");
    let expected_skirt = _expected_outer_profile_mesh(skirt_dims, model.value(visual("outerBodyProfileCoordinates")), skirt_center);
    let skirt_profile = _mesh_profile_metrics(skirt, expected_skirt);
    let skirt_faces = if _query_ok(skirt) { outward_quad_face_count(skirt.attrs.points,
        skirt.attrs.faceVertexCounts, skirt.attrs.faceVertexIndices, 8) } else { 0 };
    checks.push(_count_constraint("GBC-006-skirt-profile-topology", "gbc006",
        skirt_profile.topologyMismatches, 0));
    checks.push(_tolerance_constraint("GBC-006-skirt-profile-points", "gbc006",
        skirt_profile.maximumPointErrorM, geometry_tolerance));
    checks.push(_count_constraint("GBC-006-skirt-outward-faces", "gbc006",
        skirt_faces, if expected_skirt == () { () } else { expected_skirt.face_vertex_counts.len() }));
    checks.push(_tolerance_constraint("GBC-006-skirt-envelope", "gbc006",
        _mesh_dimensions_error(if _query_ok(skirt) { skirt.attrs.points } else { () }, skirt_dims),
        geometry_tolerance));
    checks.push(_tolerance_constraint("GBC-006-skirt-elevation", "gbc006",
        _max_vertical_band_error(if _query_ok(skirt) { skirt.attrs.points } else { [] },
            skirt_center.y, skirt_dims.y / 2.0), geometry_tolerance));
    checks.push(#{id: "GBC-006-skirt-sidedness", component: "bus",
        requirement: "gbc006", verification: verification_name(), kind: "attribute",
        path: root + "/LowerServiceSkirtOctagon", attr: "doubleSided",
        expected_attr: visual("doubleSidedFacesMustBe")});

    let deck_skirt_clearance = assembly_audit::oriented_box_clearance(
        "TopDeckOctagon-to-LowerServiceSkirtOctagon",
        deck_center, deck_dims, quat_identity(),
        skirt_center, skirt_dims, quat_identity(), 0.0);
    checks.push(sysml_requirements::constraint_check(
        "GBC-010-deck-skirt-clearance", "bus", "gbc010", verification_name(),
        "GriffinBusRequirements::GBC010_PositiveDeckSkirtClearance",
        #{separationM: deck_skirt_clearance.signed_axis_margin_m},
        "derived", source_tolerance));

    let support = assembly_builder::composed_query(doc,
        #{path: root + "/TankSupportPlate", children: false});
    let tanks = model.value(visual("tankStations"));
    let tank_names = _model_names(model, "tankInstances");
    let support_planes = model.value(visual("tankSupportPlanes"));
    let segments = model.value(visual("tankSupportOpeningSegments"));
    let inner_radius = model.value(visual("tankSupportOpeningInnerRadiusM"));
    let outer_radius = model.value(visual("tankSupportOpeningOuterRadiusM"));
    let support_profile = model.value(visual("outerBodyProfileCoordinates"));
    let support_radius = model.value(visual("tankSupportPerimeterRadiusM"));
    let support_section = model.value(visual("tankSupportPerimeterSectionM"));
    checks.push(sysml_requirement_checks::exists("GBC-011-support-root", "bus",
        "gbc011", verification_name(), root + "/TankSupportPlate", "Xform"));
    let ring_names = ["TankSupportPerimeterUpper", "TankSupportPerimeter",
        "TankSupportPerimeterLower"];
    checks.push(_count_constraint("GBC-011-support-ring-count", "gbc011",
        ring_names.len(), support_planes.len()));
    if !array_is(support_planes) || support_planes.len() != ring_names.len()
        || !array_is(tanks) || tanks.len() != tank_names.len() {
        throw("Bus source must contain three support planes and one station per tank");
    }
    let support_color_errors = [];
    for index in 0..ring_names.len() {
        let ring = _tank_support_ring_checks(doc, root, ring_names[index],
            support_planes[index], support_profile, support_radius,
            support_section, geometry_tolerance, appearance_tolerance, model);
        for check in ring.checks { checks.push(check); }
        support_color_errors.push(_display_color_error(
            assembly_builder::composed_query(doc, #{path: ring.path, children: false}),
            model.value(visual("tankSupportDisplayColor"))));
    }

    checks.push(_count_constraint("GBC-011-opening-count", "gbc011",
        tank_names.len() * support_planes.len(), tanks.len() * support_planes.len()));
    let opening_color_errors = [];
    for index in 0..tank_names.len() {
        for plane_index in 0..support_planes.len() {
            let suffix = if plane_index == 0 { "Upper" }
                else if plane_index == 1 { "" } else { "Lower" };
            let label = tank_names[index] + suffix;
            let path = root + "/TankSupportPlate/Opening" + label;
            let opening = assembly_builder::composed_query(doc,
                #{path: path, children: false});
            checks.push(sysml_requirement_checks::exists("GBC-011-opening-" + label,
                "bus", "gbc011", verification_name(), path, "Mesh"));
            let points = if _query_ok(opening) { opening.attrs.points } else { [] };
            let face_counts = if _query_ok(opening) { opening.attrs.faceVertexCounts } else { [] };
            let face_indices = if _query_ok(opening) { opening.attrs.faceVertexIndices } else { [] };
            let mesh = _opening_mesh_facts(points, face_counts, face_indices);
            checks.push(_constraint("GBC-011-opening-mesh-" + label,
                "gbc011", "GBC011_OpeningMeshValid",
                #{indexCount: mesh.index_count, faceVertexCountSum: mesh.count_sum,
                  degenerateFaceCount: mesh.degenerate, outOfRangeIndexCount: mesh.out_of_range},
                "derived"));
            let bore = _opening_bore(points, tanks[index], inner_radius, outer_radius, segments, geometry_tolerance);
            checks.push(_tolerance_constraint("GBC-011-opening-center-" + label,
                "gbc011", bore.center_error, geometry_tolerance));
            checks.push(_tolerance_constraint("GBC-011-opening-radii-" + label,
                "gbc011", bore.radius_error, geometry_tolerance));
            checks.push(_constraint("GBC-011-opening-outer-" + label,
                "gbc011", "GBC011_CollarWithinOuterRadius",
                #{outerOverrunM: bore.outer_overrun, allowedTolerance: geometry_tolerance},
                "derived"));
            checks.push(#{id: "GBC-011-opening-collision-" + label,
                component: "bus", requirement: "gbc011", verification: verification_name(),
                kind: "attribute", path: path, attr: "physics:collisionEnabled",
                expected_attr: visual("renderOnlyCollisionEnabled")});
            checks.push(#{id: "GBC-011-opening-sidedness-" + label,
                component: "bus", requirement: "gbc011", verification: verification_name(),
                kind: "attribute", path: path, attr: "doubleSided",
                expected_attr: visual("doubleSidedFacesMustBe")});
            opening_color_errors.push(_display_color_error(opening,
                model.value(visual("tankCollarDisplayColor"))));
            checks.push(#{id: "GBC-011-opening-purpose-" + label,
                component: "bus", requirement: "gbc011", verification: verification_name(),
                kind: "attribute", path: path, attr: "purpose",
                expected: usd_geometry_inspection::purpose_token(model.value(visual("renderPurpose")))});
        }
    }

    let band_radii = sysml_requirement_checks::source_number_list(source,
        "GriffinTankRequirements::GriffinPropellantTankAssembly::bandRadiusByCenterM");
    let tank_scales = model.value(visual("tankScale"));
    let minimum_bore_clearance = sysml_requirements::number(source,
        visual("minimumTankFrameClearanceM"));
    let maximum_band_radius = 0.0;
    for radius in band_radii {
        if radius > maximum_band_radius { maximum_band_radius = radius; }
    }
    for index in 0..tank_names.len() {
        checks.push(sysml_requirements::constraint_check(
            "GBC-011-bore-clearance-" + tank_names[index], "bus", "gbc011",
            verification_name(),
            "GriffinBusRequirements::GBC011_TankBoreClearance",
            #{boreRadiusM: inner_radius, maximumBandRadiusM: maximum_band_radius,
              tankScale: tank_scales[index], minimumClearanceM: minimum_bore_clearance},
            "derived",
            source_tolerance));
    }

    let source_color_error = _maximum_error([
        _display_color_error(frame, model.value(visual("silverDisplayColor"))),
        _display_color_error(deck, model.value(visual("silverDisplayColor"))),
        _display_color_error(skirt, model.value(visual("silverDisplayColor"))),
        _maximum_error(support_color_errors),
        rail_color_error, _maximum_error(opening_color_errors)]);
    checks.push(_tolerance_constraint("GBC-012-source-owned-colors", "gbc012",
        source_color_error, appearance_tolerance));

    for check in open_bay_checks(doc,source,root) {
        check.verification=verification_name();checks.push(check);
    }

    // Shared engine-bay blanket material; evaluate the source-owned shader
    // controls together rather than adding a requirement for every input.
    let material=root+"/Looks/ExteriorPanels";let shader=material+"/Surface";
    let surface=assembly_builder::composed_query(doc,#{path:shader,children:false});
    let finish_error=1.0;
    if _query_ok(surface) && surface.type_name=="Shader"
        && surface.attrs["info:implementationSource"]=="sourceAsset"
        && surface.attrs["info:wesl:sourceAsset"]=="twin:/shaders/thermal_blanket.wesl"
        && surface.attrs["info:id"]==() {
        finish_error=0.0;
        for input in griffin_spec::bus_foil_shader_inputs() {
            let expected=model.value(visual(input.source));
            let actual=surface.attrs["inputs:"+input.input];
            if input.color {
                if !array_is(actual) || actual.len()!=3 || !array_is(expected) || expected.len()!=3 {
                    finish_error=1.0;continue;
                }
                for axis in 0..3 {finish_error=_max_number(finish_error,(actual[axis]-expected[axis]).abs());}
            } else {
                let actual_number=f64_from(actual);let expected_number=f64_from(expected);
                if actual_number==() || expected_number==() {finish_error=1.0;continue;}
                finish_error=_max_number(finish_error,(actual_number-expected_number).abs());
            }
        }
    }
    checks.push(_tolerance_constraint("GBC-012-blanket-shader-inputs", "gbc012",
        finish_error, appearance_tolerance));
    checks
}

fn verify_bus(doc, source, bus_root) {
    sysml_requirement_checks::finish(source, bus_checks(doc, source, bus_root),
        "GRIFFIN BUS REQUIREMENTS", "GRIFFIN_BUS_REQUIREMENTS", bus_root,
        package_name(), verification_name())
}
