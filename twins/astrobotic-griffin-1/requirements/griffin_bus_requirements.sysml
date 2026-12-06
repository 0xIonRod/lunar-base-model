package GriffinBusRequirements {
    private import ScalarValues::Real;
    private import ScalarValues::Boolean;
    /* The bus is a real SysML composition, not a String list of child names.
     * Metric design values are owned by GriffinVisualConfiguration. */
    part def GriffinBusFrameStructure;
    part def GriffinPayloadDeck;
    part def GriffinLowerServiceSkirt;
    part def GriffinAvionicsDeck;
    part def GriffinAvionicsPod;

    part def GriffinBusComponent {
        part perimeterFrame : GriffinBusFrameStructure;
        part payloadDeck : GriffinPayloadDeck;
        part lowerServiceSkirt : GriffinLowerServiceSkirt;
        part avionicsDeck : GriffinAvionicsDeck;
        part avionicsPod : GriffinAvionicsPod;
    }

    constraint def GBC010_PositiveDeckSkirtClearance {
        in separationM : Real;
        separationM > 0.0;
    }

    constraint def GBC011_TankBoreClearance {
        in boreRadiusM : Real;
        in maximumBandRadiusM : Real;
        in tankScale : Real;
        in minimumClearanceM : Real;
        boreRadiusM - maximumBandRadiusM * tankScale >= minimumClearanceM;
    }

    constraint def GBC_SupportClearance {
        in measuredClearanceM : Real;
        in requiredClearanceM : Real;
        measuredClearanceM >= requiredClearanceM;
    }

    constraint def GBC_ObservedCountEquals {
        in observedCount : Real;
        in expectedCount : Real;
        observedCount == expectedCount;
    }

    constraint def GBC_MeasurementWithinTolerance {
        in absoluteError : Real;
        in allowedTolerance : Real;
        absoluteError >= 0.0 and absoluteError <= allowedTolerance;
    }

    constraint def GBC011_OpeningMeshValid {
        in indexCount : Real;
        in faceVertexCountSum : Real;
        in degenerateFaceCount : Real;
        in outOfRangeIndexCount : Real;
        indexCount == faceVertexCountSum
            and degenerateFaceCount == 0.0
            and outOfRangeIndexCount == 0.0;
    }

    constraint def GBC011_CollarWithinOuterRadius {
        in outerOverrunM : Real;
        in allowedTolerance : Real;
        outerOverrunM <= allowedTolerance;
    }

    constraint def GBC001_VisibleComponentIdentity {
        in busRootPresent : Boolean;
        in perimeterFramePresent : Boolean;
        in topDeckPresent : Boolean;
        in lowerSkirtPresent : Boolean;
        busRootPresent and perimeterFramePresent and topDeckPresent and lowerSkirtPresent;
    }
    constraint def GBC003_IndependentPhysicsOwnership {
        in completeSubtreeObserved : Boolean;
        in additionalRigidOrMassOwners : Real;
        in enabledCollisionShapes : Real;
        in flightBodyOwnsPhysics : Boolean;
        completeSubtreeObserved and additionalRigidOrMassOwners == 0.0
            and enabledCollisionShapes == 0.0 and flightBodyOwnsPhysics;
    }
    constraint def GBC004_ResolvedProvenance {
        in declaredRequirementCount : Real;
        in requirementsWithResolvedSources : Real;
        declaredRequirementCount > 0.0
            and requirementsWithResolvedSources == declaredRequirementCount;
    }

    requirement def GBC001_BusIdentity {
        doc /* GBC-001 [component identity] the composed bus shall contain an active, visible Xform root and active, visible PerimeterFrame, TopDeckOctagon and LowerServiceSkirtOctagon meshes. The octagonal and open-bay geometry is accepted separately under GBC-008 and GBC-009. */
        require GBC001_VisibleComponentIdentity;
    }
    requirement def GBC003_BusPresentationOwnership {
        doc /* GBC-003 [physics ownership] the complete composed bus subtree shall contain no additional rigid-body or mass owners and no enabled collision shapes. The containing vehicle shall retain its PhysicsRigidBodyAPI and PhysicsMassAPI. A CollisionAPI on a presentation mesh is permitted only with collisionEnabled explicitly false. Verification inspects every descendant, including nested support meshes. */
        require GBC003_IndependentPhysicsOwnership;
    }
    requirement def GBC004_BusTraceability {
        doc /* GBC-004 [source traceability] each bus requirement selected by Verify_GriffinBusRequirements shall resolve one unambiguous provenance-catalog evidence owner and at least one source with a nonempty typed locator and enumeration role. Verification uses source-scoped element handles; a verify relationship alone is insufficient. */
        require GBC004_ResolvedProvenance;
    }
    requirement def GBC005_BusFrameGeometry {
        doc /* GBC-005 [geometry] the internal eight-sided frame shall comprise eight upper and eight lower perimeter beams plus eight named corner posts. Plan span, frame height, and member stock shall resolve from GriffinVisualConfiguration and remain replaceable presentation estimates documented in griffin-size-evidence.md; the NASA whole-lander envelope is not a current core measurement. */
        require GBC_MeasurementWithinTolerance;
    }
    requirement def GBC006_DeckGeometry {
        doc /* GBC-006 [geometry] the active TopDeckOctagon shall use typed dimensions and center datums from GriffinVisualConfiguration; the separate avionics deck remains a smaller service platform. These are presentation estimates inside the source-owned bus envelope, with rationale in griffin-size-evidence.md. */
        require GBC_ObservedCountEquals;
        require GBC_MeasurementWithinTolerance;
    }
    requirement def GBC007_AssemblyRailGeometry {
        doc /* GBC-007 [geometry] the composed bus shall expose the eight named Y-axis frame rails, with dimensions and signed X/Y/Z stations resolved from the typed visual configuration; the rails are render-only. */
        require GBC_MeasurementWithinTolerance;
    }
    requirement def GBC008_OctagonalBodyShape {
        doc /* GBC-008 [geometry] the internal body frame shall be eight-sided and built from sixteen perimeter members, with outward-wound quad faces and single-sided rendering. The complete open-bay presentation inventory is checked separately under GBC-009. Source: typed GriffinVisualConfiguration and OpenUSD UsdGeomMesh topology. Rationale: verify composed mesh topology and normals directly. */
        require GBC_ObservedCountEquals;
    }
    requirement def GBC009_OpenSideBays {
        doc /* GBC-009 [configuration/appearance] the bus shall expose its source-enumerated structural bays, support rings and tank openings below the separate photovoltaic bank. Its complete direct-child inventory shall match busStructureInstances plus frameRails and any explicitly declared empty Xform mount sockets carrying LunCoMountSocketAPI; the frame, deck and support meshes shall also satisfy their independent geometry requirements. Source: Astrobotic's 15 June 2026 hardware photograph, https://www.astrobotic.com/wp-content/uploads/2026/06/26.06.15_Griffin-1_PressConference_1348_Edit-scaled.jpg, shows wrapped tank contours and exposed support members below the photovoltaic faces. This supports an open presentation around the separately modeled tanks, not a continuous flat octagonal exterior belt. The internal octagonal dimensions remain explicitly unqualified packaging estimates; the photograph provides no calibrated dimensions for hidden structure. Ground handling stands are excluded from the flight component. */
        require GBC_ObservedCountEquals;
        require GBC_MeasurementWithinTolerance;
    }
    requirement def GBC010_DeckSkirtSeparation {
        doc /* GBC-010 [assembly geometry] the upper payload deck and lower service skirt shall remain distinct, non-intersecting envelopes in the bus frame. Verification uses the oriented-box separating-axis margin computed from their typed SysML Dimensions and Position values. Rationale: this preserves a real service bay instead of allowing two separately named solids to collapse into an overlapping slab. The spacing is derived from the authored centers and thicknesses, not duplicated as another clearance literal. */
        require GBC010_PositiveDeckSkirtClearance;
    }
    requirement def GBC011_TankSupportOpenings {
        doc /* GBC-011 [assembly geometry] the bus shall contain three separate octagonal tank-support rings on the typed upper, middle, and lower support planes, all using the shared bus profile. Each ring shall carry four annular through-opening collars whose centers and bore radii follow the typed tank stations. Where two collars on one support plane cover the same area, that shared coplanar coverage is clipped from one of them: every collar keeps its full bore and stays within its outer radius, but may lose outer coverage. Four cardinal columns shall connect the upper bus-deck surface to the payload-frame underside. Two orthogonal crossmembers shall meet that underside, the central payload plate, and the upper central shell, with no floating vertical interface beyond geometryVerificationToleranceM. Their section and station datums derive from the visual configuration; these are packaging estimates, not structural qualification. The upper and lower central bucket profile vertices are authored directly in the bus component frame; their local translation and rotation shall be zero and scale unity, so no instance offset detaches them from these source-defined planes. This identity placement is a coordinate convention, not a measured hardware dimension. The support perimeters and twelve collars shall bind reusable standard USD surface materials using tankSupportDisplayColor and tankCollarDisplayColor, respectively, with the shared silverMetallic and silverRoughness. These are reference-informed appearance estimates, not measured optical properties or a structural alloy assignment. Reference: https://www.esa.int/ESA_Multimedia/Images/2022/09/Griffin_lander. All twelve collars shall clear the scaled retention bands by the shared minimumTankFrameClearanceM datum, preserve open bores, and remain render-only. Upper and lower shell ring radii and heights shall match the configuration profile within the geometry tolerance. Their compact diameters preserve tank and peripheral nozzle space instead of sweeping a solid shell through those owners. These are explicitly replaceable visual-study assumptions because the supplier interface drawing is not public. */
        require GBC_ObservedCountEquals;
        require GBC_MeasurementWithinTolerance;
        require GBC011_TankBoreClearance;
        require GBC_SupportClearance;
        require GBC011_OpeningMeshValid;
        require GBC011_CollarWithinOuterRadius;
    }
    requirement def GBC012_SourceOwnedAppearance {
        doc /* GBC-012 [appearance] the composed bus display colors shall match the linear values declared once in GriffinVisualConfiguration; scene builders shall not author an independent palette. Exposed perimeter, deck, payload support, rails and service-skirt members shall share one standard USD material using silverDisplayColor, silverMetallic and silverRoughness; avoid per-member copies of that palette. Astrobotic identifies the frame as aluminum, https://www.astrobotic.com/lunar-delivery/landers/griffin-lander/ ; silver structure is visible in https://www.pghtech.org/UserFiles/Image/OnRAMP/Astrobotic/griffin.png . The shared engine-bay blanket material template shall use the twin:/shaders/thermal_blanket.wesl shader and the bodySkinDisplayColor/busFoil controls. The engine-skirt component references this template through USD composition. The silver blanket is a presentation finish and does not establish a flight blanket stack. No additional collision or mass is introduced. Renderer values are appearance estimates, not measured reflectance or qualified alloy/coating properties. */
        require GBC_MeasurementWithinTolerance;
    }

    requirement <'GBC-001'> gbc001 : GBC001_BusIdentity { subject bus : GriffinBusComponent; }
    requirement <'GBC-003'> gbc003 : GBC003_BusPresentationOwnership { subject bus : GriffinBusComponent; }
    requirement <'GBC-004'> gbc004 : GBC004_BusTraceability { subject bus : GriffinBusComponent; }
    requirement <'GBC-005'> gbc005 : GBC005_BusFrameGeometry { subject bus : GriffinBusComponent; }
    requirement <'GBC-006'> gbc006 : GBC006_DeckGeometry { subject bus : GriffinBusComponent; }
    requirement <'GBC-007'> gbc007 : GBC007_AssemblyRailGeometry { subject bus : GriffinBusComponent; }
    requirement <'GBC-008'> gbc008 : GBC008_OctagonalBodyShape { subject bus : GriffinBusComponent; }
    requirement <'GBC-009'> gbc009 : GBC009_OpenSideBays { subject bus : GriffinBusComponent; }
    requirement <'GBC-010'> gbc010 : GBC010_DeckSkirtSeparation { subject bus : GriffinBusComponent; }
    requirement <'GBC-011'> gbc011 : GBC011_TankSupportOpenings { subject bus : GriffinBusComponent; }
    requirement <'GBC-012'> gbc012 : GBC012_SourceOwnedAppearance { subject bus : GriffinBusComponent; }

    verification def Verify_GriffinBusOpenBays {
        subject bus : GriffinBusComponent;
        objective { verify gbc009; }
    }

    verification def Verify_GriffinBusRequirements {
        subject bus : GriffinBusComponent;
        objective {
            verify gbc001;
            verify gbc003;
            verify gbc004;
            verify gbc005;
            verify gbc006;
            verify gbc007;
            verify gbc008;
            verify gbc009;
            verify gbc010;
            verify gbc011;
            verify gbc012;
        }
    }
}
