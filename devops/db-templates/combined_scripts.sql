
-- Start of file: 2025_11_18_add_dependentID_to_protectionTax.sql

/*
Description:	Add dependentID column to protection tax tables
Author:			Daniel Oudmayer
Email:			doudmayer@pps.co.za
Date:			26/11/2025
*/


ALTER TABLE "public"."usersProtectionDeathTax"
    ADD COLUMN IF NOT EXISTS "dependentID" INTEGER DEFAULT NULL;

ALTER TABLE "public"."usersProtectionDisabilityTax"
    ADD COLUMN IF NOT EXISTS "dependentID" INTEGER DEFAULT NULL;


-- End of file: 2025_11_18_add_dependentID_to_protectionTax.sql


-- Start of file: 2025_11_18_add_entraID_to_users.sql

/*
Description:	Add entraID column to users table for Entra ID authentication
Author:			Daniel Oudmayer
Email:			doudmayer@pps.co.za
Date:			12/12/2025
*/


ALTER TABLE "public"."users"
    ADD COLUMN IF NOT EXISTS "entraID" VARCHAR(255) DEFAULT NULL;


-- End of file: 2025_11_18_add_entraID_to_users.sql


-- Start of file: 2025_11_18_add_pensionWithdrawelsPresentValue.sql

/*
Description:	Add pensionWithdrawelsPresentValue column to protection living annuities tables
Author:			Daniel Oudmayer
Email:			doudmayer@pps.co.za
Date:			25/11/2025
*/


ALTER TABLE "public"."usersProtectionDeathLivingAnnuitiesFuture"
    ADD COLUMN IF NOT EXISTS "pensionWithdrawelsPresentValue" DECIMAL DEFAULT NULL;

ALTER TABLE "public"."usersProtectionDisabilityLivingAnnuitiesFuture"
    ADD COLUMN IF NOT EXISTS "pensionWithdrawelsPresentValue" DECIMAL DEFAULT NULL;

ALTER TABLE "public"."usersProtectionDeathRetirementAnnuitiesFuture"
    ADD COLUMN IF NOT EXISTS "retirementAnnuityWithdrawelsPresentValue" DECIMAL DEFAULT NULL;

ALTER TABLE "public"."usersProtectionDisabilityRetirementAnnuitiesFuture"
    ADD COLUMN IF NOT EXISTS "retirementAnnuityWithdrawelsPresentValue" DECIMAL DEFAULT NULL;


-- End of file: 2025_11_18_add_pensionWithdrawelsPresentValue.sql


-- Start of file: 2025_11_18_add_voluntaryFundsEndOfYearPresentValue.sql

/*
Description:	Add voluntaryFundsEndOfYearPresentValue column to preRetirementFundsChartProtectionDisability table
Author:			Daniel Oudmayer
Email:			doudmayer@pps.co.za
Date:			11/12/2025
*/


ALTER TABLE "public"."preRetirementFundsChartProtectionDisability"
    ADD COLUMN IF NOT EXISTS "voluntaryFundsEndOfYearPresentValue" DECIMAL DEFAULT NULL;


-- End of file: 2025_11_18_add_voluntaryFundsEndOfYearPresentValue.sql


-- Start of file: 2025_11_18_usersRiskSummary.sql

/*
Description:	Alter TYPE of columns to numeric(20,2)
Author:			Marcel Schmidt
Email:			mschmidt@pps.co.za
Date:			18/11/2025
*/


ALTER TABLE "public"."usersRiskSummary"
    ALTER COLUMN "lumpsumProvision" TYPE numeric(20,2),
    ALTER COLUMN "lumpsumNeed" TYPE numeric(20,2),
    ALTER COLUMN "lumpsumDifference" TYPE numeric(20,2),
    ALTER COLUMN "incomeProvision" TYPE numeric(20,2),
    ALTER COLUMN "incomeNeed" TYPE numeric(20,2),
    ALTER COLUMN "incomeDifference" TYPE numeric(20,2),
    ALTER COLUMN "criticalIllnessMedicalAidCover" TYPE numeric(20,2),
    ALTER COLUMN "criticalIllnessOwnAmount" TYPE numeric(20,2);
-- End of file: 2025_11_18_usersRiskSummary.sql

