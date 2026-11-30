package FlipFirstNightRequirements {
    private import ScalarValues::*;
    part def ParkedNightStudy {
        doc /* Reduced post-egress thermal study. Limits are engineering assumptions for this comparison. */
        attribute minimumPackK : Real = 253.0;
        attribute minimumComputerK : Real = 243.0;
        attribute minimumChargingK : Real = 268.0;
        attribute minimumBusV : Real = 24.0;
        attribute requiredBootJ : Real = 3000.0;
        attribute reserveFraction : Real = 0.03;
    }
    requirement def RecoverAfterShadow {
        doc /* Both pack cores and the avionics must stay within the study survival range during darkness.
        Recovery needs a powered start and positive charging after local first light. */
        subject rover : ParkedNightStudy;
    }
    requirement <'FLN-001'> recover : RecoverAfterShadow { subject rover : ParkedNightStudy; }
    verification def Verify_ParkedNight {
        subject rover : ParkedNightStudy;
        objective { verify recover; }
    }
}
