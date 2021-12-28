create procedure [dbo].[sp_br_Consolidate_PPC_And_PC_Tables_Inbound]
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will consolidate data in the PendingPersCoverage50
			and PersonCoverage50 tables into a consolidated table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		06/13/2003

History:	Hung Bui		06/13/2003		Created

Notes:		

Sample:

exec 	sp_br_Consolidate_PPC_And_PC_Tables_Inbound EmployersID, JobID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/******************************************************************
		Clean out date
*******************************************************************/
DELETE	CPPC
FROM	ConsolidatedPendingPersCoverage50 AS CPPC
WHERE	[mapEmployersID] = @intEmployersID
AND		[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		Populate ConsolidatedPendingPersCoverage50 table with data
		from PersonCoverage50 table that is not already in 
		PendingPersCoverage50 table
*******************************************************************/
INSERT	INTO ConsolidatedPendingPersCoverage50

SELECT	PC.[mapEmployersID],                                               -- [mapEmployersID]
		PC.[mapJobsID],                                                    -- [mapJobsID]
		PC.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
		PC.[PersonsCoverageID],                                            -- [PersonsCoverageID]
		PC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
		PC.[PersonsID],                                                    -- [PersonsID]
		PC.[CampusPersonsID],                                              -- [CampusPersonsID]
		PC.[ProductsID],                                                   -- [ProductsID]
		PC.[OptionsID],                                                    -- [OptionsID]
		PC.[EmployersID],                                                  -- [EmployersID]
		PC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
		PC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
		PC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
		PC.[CoverageEndDate],                                              -- [CoverageEndDate]
		PC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
		PC.[ProductStartDate],                                             -- [ProductStartDate]
		PC.[CarrierStartDate],                                             -- [CarrierStartDate]
		PC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
		PC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
		PC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
		PC.[PseudoSSN],                                                    -- [PseudoSSN]
		PC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
		PC.[eeEventID],                                                    -- [eeEventID]
		PC.[EventDate],                                                    -- [EventDate]
		PC.[PCPName1],                                                     -- [PCPName1]
		PC.[PCPName2],                                                     -- [PCPName2]
		PC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
		PC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
		PC.[AssignmentDate],                                               -- [AssignmentDate]
		PC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
		PC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
		PC.[GoalAmount],                                                   -- [GoalAmount]
		PC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
		PC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
		PC.[MonthlyPremium],                                               -- [MonthlyPremium]
		PC.[Volume],                                                       -- [Volume]
		PC.[EmployerKey],                                                  -- [EmployerKey]
		PC.[Rate],                                                         -- [Rate]
		PC.[RatePer],                                                      -- [RatePer]
		PC.[TaxFlag],                                                      -- [TaxFlag]
		PC.[BillingCode],                                                  -- [BillingCode]
		PC.[ReasonID],                                                     -- [ReasonID]
		PC.[ReasonText],                                                   -- [ReasonText]
		PC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
		PC.[ConfirmationFlag],                                             -- [ConfirmationFlag]
		PC.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
		PC.[DataChangeDate],                                               -- [DataChangeDate]
		PC.[AuditLogonID],                                                 -- [AuditLogonID]
		PC.[ChangeFlag]                                                   -- [ChangeFlag]
FROM	PersonCoverageCampus AS PC
		LEFT JOIN PendingPersCoverageCampus AS PPC
			ON 	PPC.[PersonsID] 	= PC.[PersonsID]
			AND	PPC.[ProductsID] 	= PC.[ProductsID]
WHERE	PC.[mapJobsID] = @intJobsID
AND		PPC.[PersonsID] IS NULL
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Populate ConsolidatedPendingPersCoverage50 table with data
		from PendingPersCoverage50 table
*******************************************************************/
INSERT	INTO ConsolidatedPendingPersCoverage50

SELECT	PPC.[mapEmployersID],                                               -- [mapEmployersID]
		PPC.[mapJobsID],                                                    -- [mapJobsID]
		PPC.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
		PPC.[PersonsCoverageID],                                            -- [PersonsCoverageID]
		PPC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
		PPC.[PersonsID],                                                    -- [PersonsID]
		PPC.[CampusPersonsID],                                              -- [CampusPersonsID]
		PPC.[ProductsID],                                                   -- [ProductsID]
		PPC.[OptionsID],                                                    -- [OptionsID]
		PPC.[EmployersID],                                                  -- [EmployersID]
		PPC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
		PPC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
		PPC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
		PPC.[CoverageEndDate],                                              -- [CoverageEndDate]
		PPC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
		PPC.[ProductStartDate],                                             -- [ProductStartDate]
		PPC.[CarrierStartDate],                                             -- [CarrierStartDate]
		PPC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
		PPC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
		PPC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
		PPC.[PseudoSSN],                                                    -- [PseudoSSN]
		PPC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
		PPC.[eeEventID],                                                    -- [eeEventID]
		PPC.[EventDate],                                                    -- [EventDate]
		PPC.[PCPName1],                                                     -- [PCPName1]
		PPC.[PCPName2],                                                     -- [PCPName2]
		PPC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
		PPC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
		PPC.[AssignmentDate],                                               -- [AssignmentDate]
		PPC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
		PPC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
		PPC.[GoalAmount],                                                   -- [GoalAmount]
		PPC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
		PPC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
		PPC.[MonthlyPremium],                                               -- [MonthlyPremium]
		PPC.[Volume],                                                       -- [Volume]
		PPC.[EmployerKey],                                                  -- [EmployerKey]
		PPC.[Rate],                                                         -- [Rate]
		PPC.[RatePer],                                                      -- [RatePer]
		PPC.[TaxFlag],                                                      -- [TaxFlag]
		PPC.[BillingCode],                                                  -- [BillingCode]
		PPC.[ReasonID],                                                     -- [ReasonID]
		PPC.[ReasonText],                                                   -- [ReasonText]
		PPC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
		PPC.[ConfirmationFlag],                                             -- [ConfirmationFlag]
		PPC.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
		PPC.[DataChangeDate],                                               -- [DataChangeDate]
		PPC.[AuditLogonID],                                                 -- [AuditLogonID]
		PPC.[ChangeFlag]                                                   -- [ChangeFlag]
FROM	PendingPersCoverageCampus AS PPC
WHERE	PPC.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Cleaning out data from table.'
			WHEN 2 THEN 'Error There was a Problem Populating table with data from PersonCoverageCampus.'
			WHEN 3 THEN 'Error There was a Problem Populating table with data from PendingPersCoverageCampus.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
