package FlipRequirements {
    private import ScalarValues::Real;
    private import ScalarValues::String;
    private import GriffinRequirementSources::TwinAssetPath;
    private import GriffinRequirementSources::UsdPrimPath;
    private import FlipCadRequirements::CadStudy;

    enum def FlipWheelStation { FL; RL; FR; RR; }
    // `differential` is the LunCoSim steering geometry token for skid steer.
    enum def FlipSteeringMode { differential; }

    part def FlipRover {
        doc /* The FLIP vehicle composes the CAD visual layers over the catalogue
         * skid rover with physical wheels, suspension sliders and a hinged solar
         * panel. Wheel geometry comes from FlipCadRequirements::CadStudy
         * (CAD X lateral, Y longitudinal with front -Y; USD X lateral, Z
         * longitudinal with front -Z). Venturi publishes 930 mm diameter for its
         * FLEX wheel, and Astrolab says FLIP uses the same full-size tires:
         * https://www.venturi.com/wp-content/uploads/2023/06/PR_19_06_2023.pdf
         * https://www.astrolab.space/flip-rover/ .
         * Mass, center of mass and inertia are the vehicle's study values, not
         * supplier mass properties. */
        attribute componentAsset : TwinAssetPath = "vehicles/flip.usda";
        attribute usdRootPath : UsdPrimPath = "/FLIP";
        attribute localFrame : String = "Y-up SI metres; X lateral, Z longitudinal; travel along -Z";
        attribute flipMassKg : Real = 343.0;
        attribute massPropertiesStatus : String = "study values; supplier mass properties and wheel loads TBD";
        attribute centerOfMassM : Real[3] = (0.0, -0.135, 0.0);
        attribute diagonalInertiaKgM2 : Real[3] = (132.4629364013672, 190.2515869140625, 66.75328826904297);
        attribute flipPayloadCapacityKg : Real = FlipCadRequirements::CadStudy::payloadCapacityKg;
        // Public 6.22 kWh / nearly 270 W post. It does not publish a pack
        // voltage or cell discharge curve, so 28 V is a study bus voltage.
        attribute batteryEnergyKWh : Real = 6.22;
        attribute solarArrayPeakPowerW : Real = 270.0;
        attribute batteryNominalVoltageV : Real = 28.0;
        attribute egressMode : String = "direct top-deck egress is public; the Twin lowers FLIP on tethers down the compact tracks";
        attribute solarArrayMode : String = "collapsible public concept; hinged CAD panel with a physical hinge drive";
        attribute mobilityStatus : String = "mobility, power, thermal, and wheel parameters are study values";
        attribute exactVehicleIcdStatus : String = "TBD";
        attribute wheelRadiusM : Real = 0.465;
        attribute wheelWidthM : Real = FlipCadRequirements::CadStudy::wheelWidthMm / FlipCadRequirements::CadStudy::millimetresPerMetre;
        attribute wheelStations : FlipWheelStation[4] = ("FL", "RL", "FR", "RR");
        attribute missionSteeringMode : FlipSteeringMode = "differential";
        // One station definition drives route guidance, egress wheel contact
        // and the requirement checks. FL/FR are the front (-Z) axle.
        attribute wheelStationX : Real[4] = (
            -FlipCadRequirements::CadStudy::trackMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre),
            -FlipCadRequirements::CadStudy::trackMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre),
             FlipCadRequirements::CadStudy::trackMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre),
             FlipCadRequirements::CadStudy::trackMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre));
        attribute wheelStationY : Real[4] = (-.235, -.235, -.235, -.235);
        attribute wheelStationZ : Real[4] = (
            -FlipCadRequirements::CadStudy::wheelbaseMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre),
             FlipCadRequirements::CadStudy::wheelbaseMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre),
            -FlipCadRequirements::CadStudy::wheelbaseMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre),
             FlipCadRequirements::CadStudy::wheelbaseMm / (2.0 * FlipCadRequirements::CadStudy::millimetresPerMetre));
    }

    requirement def FLIPV001_RoverPresentation {
        doc /* FGV-001 [integration] the composed FLIP vehicle shall include its CAD body, its four typed physical wheel stations at the source wheel radius, the hinged solar mechanism with its photovoltaics and controller, and the source differential steering geometry. */
    }
    requirement <'FGV-001'> fvg001 : FLIPV001_RoverPresentation { subject rover : FlipRover; }

    requirement def FLIPV011_OperatorRoute {
        doc /* FGV-011 [operator study interface] Alt+left-click adds points to FLIP's linked operator route; the action control starts or stops it. FLIP shall visit all accepted points upright, and manual input shall take control. Operator route edits are runtime state and shall not be restored or saved by this Twin. */
    }
    requirement <'FGV-011'> fvg011 : FLIPV011_OperatorRoute { subject rover : FlipRover; }
    verification def Verify_FLIPOperatorRoute {
        subject rover : FlipRover;
        objective { verify fvg011; }
    }

}
