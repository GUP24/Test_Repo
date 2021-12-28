CREATE PROCEDURE stage.sp_dp_DataMover_xxxCampus
								(
								@intEmployersID as int, 
								@intJobsID 	as int,
								@intNextYearMode as int
								)


AS
/******************************************************************
Purpose :	This Procedure will perform the following functions:
				1. 	Update PersonSalaryValueCampus with NexyYearSalariesCampus for NY mode = 1
				2.	Perform field corrections in PersonsCampus, DependentsCampus, DependentsAdditionalInfoCampus
					PersonCoverageCampus, DependentCoverageCampus
				3.  Remove Terminated Prod/Opt records from PersonCoverageCampus and DependentsCoverageCampus
					if the job registry key NoTermProdOpt = 1 is present.
				4.  Move NY Coverage to CY Tables if running in NY mode.


Inputs  :   EmployersID
			JobID
			NextYearMode
		
Returns :   None

Authors	:	Richard W Collins		01/25/2006

History	:	Richard W Collins		05/08/2006
			Added Code to replace PC, DC and BP records in BPCampus table with NY BP records if running in NY Mode = 1
			
			Richard W Collins		06/29/2006
			Corrected bug in RegistryKey Logic for 'NoTermProdOpt'
			where Products should be camProducts and Options should be camOptions
			
			Richard W Collins		11/20/2007	TD #2370 (BAEDI) and ITG #67960
			-- Added registry Key to preserve coverages in CYPersonCoverageCampus table
			
			Richard W Collins		01/16/2007	TD #2775 (BAEDI)
			Coding to transfer NY product / Option IDs to CY DependentCoverage
			
			Gopala					12/05/2009	TD #3689
			Coding to transfer NY PersonsLevelCoverage to CY PersonsLevelCoverage
			
			
			
			
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intNextYearMode	int


exec 		sp_dp_DataMover_xxxCampus	@intEmployersID, @intJobsID, @intNextYearMode
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE	@varReturn 				varchar(255)
DECLARE @varJobKeyValue			varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intNextYearMode	int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intNextYearMode	= x
*/

SET NOCOUNT ON

/*********************************
	TD #2370
	Next Year pulls, Replace PersonCoverageCampus with NextYearPersonCoverageCampus
**********************************/
DELETE FROM CYPersonCoverageCampus

IF	@intNextYearMode = 1
	BEGIN
	
		-- Check to see if Registry Key DP_PreserveCYCoverage = 1
		-- to Preserve CYPersonCoverageCampus
		EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DP_PreserveCYCoverage', @varJobKeyValue OUTPUT
		
		IF(@varJobKeyValue = '1')
		BEGIN
		
			INSERT 	INTO CYPersonCoverageCampus
					(
						[mapEmployersID],
						[mapJobsID],
						[mapFileLoadLogID],
						[PersonsCoverageID],
						[CampusPersonsCoverageID],
						[PersonsID],
						[CampusPersonsID],
						[ProductsID],
						[OptionsID],
						[EmployersID],
						[eeCoverageLevelsID],
						[CoverageBeginDate],
						[CoverageChangeDate],
						[CoverageEndDate],
						[TerminationAssignmentDate],
						[ProductStartDate],
						[CarrierStartDate],
						[CarrierTerminationDate],
						[ProdOptCovTerminationDate],
						[CoverageCostChangeDate],
						[PseudoSSN],
						[eeElectionTypeID],
						[eeEventID],
						[EventDate],
						[PCPName1],
						[PCPName2],
						[EstPCP1Patient],
						[EstPCP2Patient],
						[AssignmentDate],
						[PayPeriodCostPre],
						[PayPeriodCostPost],
						[GoalAmount],
						[MonthlyCostPre],
						[MonthlyCostPost],
						[MonthlyPremium],
						[Volume],
						[EmployerKey],
						[Rate],
						[RatePer],
						[TaxFlag],
						[BillingCode],
						[ReasonID],
						[ReasonText],
						[PriorCoverageMonth],
						[ConfirmationFlag],
						[ConfirmationDateTime],
						[DataChangeDate],
						[AuditLogonID],
						[ChangeFlag],
						[Credits],
						[OriginalVolume],
						[VolumeAge],
						[PaidThroughDate]
					)	
					SELECT 	 
						PC.[mapEmployersID], 												 -- [mapEmployersID]
						PC.[mapJobsID], 													 -- [mapJobsID]
						PC.[mapFileLoadLogID],											 -- [mapFileLoadLogID]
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
						PC.[ChangeFlag],                                                   -- [ChangeFlag]
						PC.[Credits],                                                      -- [Credits]
						PC.[OriginalVolume],                                               -- [OriginalVolume]
						PC.[VolumeAge],                                                    -- [VolumeAge]
						PC.[PaidThroughDate]                                               -- [PaidThroughDate]
			
			FROM PersonCoverageCampus PC
		
		END
	
		DELETE FROM PersonCoverageCampus
		
		INSERT 	INTO PersonCoverageCampus
		(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[PayPeriodCostPre],
			[PayPeriodCostPost],
			[GoalAmount],
			[MonthlyCostPre],
			[MonthlyCostPost],
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[Rate],
			[RatePer],
			[TaxFlag],
			[BillingCode],
			[ReasonID],
			[ReasonText],
			[PriorCoverageMonth],
			[ConfirmationFlag],
			[ConfirmationDateTime],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag],
			[Credits],
			[OriginalVolume],
			[VolumeAge],
			[PaidThroughDate]
		)	
		SELECT 	 
			NYPC.[mapEmployersID], 												 -- [mapEmployersID]
			NYPC.[mapJobsID], 													 -- [mapJobsID]
			NYPC.[mapFileLoadLogID],											 -- [mapFileLoadLogID]
			NYPC.[PersonsCoverageID],                                            -- [PersonsCoverageID]
			NYPC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
			NYPC.[PersonsID],                                                    -- [PersonsID]
			NYPC.[CampusPersonsID],                                              -- [CampusPersonsID]
			NYPC.[ProductsID],                                                   -- [ProductsID]
			NYPC.[OptionsID],                                                    -- [OptionsID]
			NYPC.[EmployersID],                                                  -- [EmployersID]
			NYPC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
			NYPC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
			NYPC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
			NYPC.[CoverageEndDate],                                              -- [CoverageEndDate]
			NYPC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
			NYPC.[ProductStartDate],                                             -- [ProductStartDate]
			NYPC.[CarrierStartDate],                                             -- [CarrierStartDate]
			NYPC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
			NYPC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
			NYPC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
			NYPC.[PseudoSSN],                                                    -- [PseudoSSN]
			NYPC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
			NYPC.[eeEventID],                                                    -- [eeEventID]
			NYPC.[EventDate],                                                    -- [EventDate]
			NYPC.[PCPName1],                                                     -- [PCPName1]
			NYPC.[PCPName2],                                                     -- [PCPName2]
			NYPC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
			NYPC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
			NYPC.[AssignmentDate],                                               -- [AssignmentDate]
			NYPC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
			NYPC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
			NYPC.[GoalAmount],                                                   -- [GoalAmount]
			NYPC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
			NYPC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
			NYPC.[MonthlyPremium],                                               -- [MonthlyPremium]
			NYPC.[Volume],                                                       -- [Volume]
			NYPC.[EmployerKey],                                                  -- [EmployerKey]
			NYPC.[Rate],                                                         -- [Rate]
			NYPC.[RatePer],                                                      -- [RatePer]
			NYPC.[TaxFlag],                                                      -- [TaxFlag]
			NYPC.[BillingCode],                                                  -- [BillingCode]
			NYPC.[ReasonID],                                                     -- [ReasonID]
			NYPC.[ReasonText],                                                   -- [ReasonText]
			NYPC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
			NYPC.[ConfirmationFlag],                                             -- [ConfirmationFlag]
			NYPC.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
			NYPC.[DataChangeDate],                                               -- [DataChangeDate]
			NYPC.[AuditLogonID],                                                 -- [AuditLogonID]
			NYPC.[ChangeFlag],                                                   -- [ChangeFlag]
			NYPC.[Credits],                                                      -- [Credits]
			NYPC.[OriginalVolume],                                               -- [OriginalVolume]
			NYPC.[VolumeAge],                                                    -- [VolumeAge]
			NYPC.[PaidThroughDate]                                               -- [PaidThroughDate]

		FROM NextYearPersonCoverageCampus NYPC
			
				
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END

	END	
	
	
/*********************************
	TD #3689
	Next Year pulls, Replace PersonsLevelCoverageCampus with NextYearPersonsLevelCoverageCampus
**********************************/
IF	@intNextYearMode = 1
	BEGIN
	
		DELETE FROM PersonsLevelCoverageCampus
		
		INSERT 	INTO PersonsLevelCoverageCampus
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			PersonsCoverageID,
			CampusPersonsCoverageID,
			EmployersID,
			PersonsID,
			CampusPersonsID,
			OptionsLevelsID,
			LevelFlag,
			LevelAmount,
			EmployerKey,
			DataChangeDate,
			AuditLogonID,
			ChangeFlag

		)	
		SELECT 	 
			NYPLC.mapEmployersID,
			NYPLC.mapJobsID,
			NYPLC.mapFileLoadLogID,
			NYPLC.PersonsCoverageID,
			NYPLC.CampusPersonsCoverageID,
			NYPLC.EmployersID,
			NYPLC.PersonsID,
			NYPLC.CampusPersonsID,
			NYPLC.OptionsLevelsID,
			NYPLC.LevelFlag,
			NYPLC.LevelAmount,
			NYPLC.EmployerKey,
			NYPLC.DataChangeDate,
			NYPLC.AuditLogonID,
			NYPLC.ChangeFlag
		FROM [NextYearPersonsLevelCoverageCampus] NYPLC
				
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END

	END	
		
	
/*********************************
	Next Year pulls, Replace DependentCoverageCampus with NextYearDependentCoverageCampus
**********************************/
IF	@intNextYearMode = 1
	BEGIN
	
		DELETE FROM DependentCoverageCampus
		
		INSERT 	INTO DependentCoverageCampus
		(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentCoveragesID],
			[CampusDependentCoveragesID],
			[ProductsID],				--[ProductsID],
			[OptionsID],					--[OptionsID],
			[DependentsID],
			[CampusDependentsID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[EmployersID],
			[ProductStartDate],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[OverageCoverageFlag],
			[PriorCoverageMonth],
			[ReasonID],
			[ReasonText],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[eeCoverageLevelsID],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[ChangeFlag]
		)
		SELECT 	 
			NYDC.[mapEmployersID], 												 -- [mapEmployersID]
			NYDC.[mapJobsID], 													 -- [mapJobsID]
			NYDC.[mapFileLoadLogID],											 -- [mapFileLoadLogID]
			NYDC.[DependentCoveragesID],                                         -- [DependentCoveragesID]
			NYDC.[CampusDependentCoveragesID],                                   -- [CampusDependentCoveragesID]
			NYDC.[ProductsID],
			NYDC.[OptionsID],
			NYDC.[DependentsID],                                                 -- [DependentsID]
			NYDC.[CampusDependentsID],                                           -- [CampusDependentsID]
			NYDC.[PersonsCoverageID],                                            -- [PersonsCoverageID]
			NYDC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
			NYDC.[EmployersID],                                                  -- [EmployersID]
			NYDC.[ProductStartDate],                                             -- [ProductStartDate]
			NYDC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
			NYDC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
			NYDC.[CoverageEndDate],                                              -- [CoverageEndDate]
			NYDC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
			NYDC.[PseudoSSN],                                                    -- [PseudoSSN]
			NYDC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
			NYDC.[eeEventID],                                                    -- [eeEventID]
			NYDC.[EventDate],                                                    -- [EventDate]
			NYDC.[PCPName1],                                                     -- [PCPName1]
			NYDC.[PCPName2],                                                     -- [PCPName2]
			NYDC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
			NYDC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
			NYDC.[AssignmentDate],                                               -- [AssignmentDate]
			NYDC.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
			NYDC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
			NYDC.[ReasonID],                                                     -- [ReasonID]
			NYDC.[ReasonText],                                                   -- [ReasonText]
			NYDC.[EmployerKey],                                                  -- [EmployerKey]
			NYDC.[DataChangeDate],                                               -- [DataChangeDate]
			NYDC.[AuditLogonID],                                                 -- [AuditLogonID]
			NYDC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
			NYDC.[CarrierStartDate],                                             -- [CarrierStartDate]
			NYDC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
			NYDC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
			NYDC.[ChangeFlag]                                                    -- [ChangeFlag]
		
		FROM NextYearDependentCoverageCampus NYDC
			
				
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END

	END		

/*********************************
	Next Year pulls, Copy PendingPersCoverageCampus to NextYearPendingPersCoverageCampus
**********************************/
IF	@intNextYearMode = 1
	BEGIN
	
		DELETE FROM PendingPersCoverageCampus
	
		INSERT	INTO PendingPersCoverageCampus(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PendingPersRecordID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[PayPeriodCostPre],
			[PayPeriodCostPost],
			[GoalAmount],
			[MonthlyCostPre],
			[MonthlyCostPost],
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[eeApprovalFlagID],
			[ApprovedBy],
			[ApprovalDate],
			[RejectionReason],
			[ProofDocument],
			[ProofSubmissionDate],
			[ProofRequiredDate],
			[Rate],
			[RatePer],
			[ProcessFlag],
			[TaxFlag],
			[BillingCode],
			[ReasonID],
			[ReasonText],
			[AppPersonRecordID],
			[PriorCoverageMonth],
			[ConfirmationFlag],
			[ConfirmationDateTime],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag],
			[OriginalVolume],
			[VolumeAge]
		)
		SELECT 
			NYPPC.[mapEmployersID], 												 -- [mapEmployersID]
			NYPPC.[mapJobsID], 													 -- [mapJobsID]
			NYPPC.[mapFileLoadLogID],											 -- [mapFileLoadLogID]
			ISNULL(NYPPC.[PendingPersRecordID],0),                                          -- [PendingPersRecordID]
			NYPPC.[PersonsCoverageID],                                            -- [PersonsCoverageID]
			NYPPC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
			NYPPC.[PersonsID],                                                    -- [PersonsID]
			NYPPC.[CampusPersonsID],                                              -- [CampusPersonsID]
			NYPPC.[ProductsID],                                                   -- [ProductsID]
			NYPPC.[OptionsID],                                                    -- [OptionsID]
			NYPPC.[EmployersID],                                                  -- [EmployersID]
			NYPPC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
			NYPPC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
			NYPPC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
			NYPPC.[CoverageEndDate],                                              -- [CoverageEndDate]
			NYPPC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
			NYPPC.[ProductStartDate],                                             -- [ProductStartDate]
			NYPPC.[CarrierStartDate],                                             -- [CarrierStartDate]
			NYPPC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
			NYPPC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
			NYPPC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
			NYPPC.[PseudoSSN],                                                    -- [PseudoSSN]
			NYPPC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
			NYPPC.[eeEventID],                                                    -- [eeEventID]
			NYPPC.[EventDate],                                                    -- [EventDate]
			NYPPC.[PCPName1],                                                     -- [PCPName1]
			NYPPC.[PCPName2],                                                     -- [PCPName2]
			NYPPC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
			NYPPC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
			NYPPC.[AssignmentDate],                                               -- [AssignmentDate]
			NYPPC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
			NYPPC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
			NYPPC.[GoalAmount],                                                   -- [GoalAmount]
			NYPPC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
			NYPPC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
			NYPPC.[MonthlyPremium],                                               -- [MonthlyPremium]
			NYPPC.[Volume],                                                       -- [Volume]
			NYPPC.[EmployerKey],                                                  -- [EmployerKey]
			NYPPC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
			NYPPC.[ApprovedBy],                                                   -- [ApprovedBy]
			NYPPC.[ApprovalDate],                                                 -- [ApprovalDate]
			NYPPC.[RejectionReason],                                              -- [RejectionReason]
			NYPPC.[ProofDocument],                                                -- [ProofDocument]
			NYPPC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
			NYPPC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
			NYPPC.[Rate],                                                         -- [Rate]
			NYPPC.[RatePer],                                                      -- [RatePer]
			ISNULL(NYPPC.[ProcessFlag],0),                                                  -- [ProcessFlag]
			NYPPC.[TaxFlag],                                                      -- [TaxFlag]
			NYPPC.[BillingCode],                                                  -- [BillingCode]
			NYPPC.[ReasonID],                                                     -- [ReasonID]
			NYPPC.[ReasonText],                                                   -- [ReasonText]
			NYPPC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
			NYPPC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
			NYPPC.[ConfirmationFlag],                                             -- [ConfirmationFlag]
			NYPPC.[ConfirmationDateTime],                                      -- [ConfirmationDateTime]
			NYPPC.[DataChangeDate],                                               -- [DataChangeDate]
			NYPPC.[AuditLogonID],                                                 -- [AuditLogonID]
			NYPPC.[ChangeFlag],                                                   -- [ChangeFlag]
			NYPPC.[OriginalVolume],                                               -- [OriginalVolume]
			NYPPC.[VolumeAge]													  -- [VolumeAge]	
			
		FROM	NextYearPendingPersCoverageCampus NYPPC
			
	END
		
	
/*********************************
	Next Year pulls, update PayCycleIDs with NextYearSalariesCampus PayCycleID
**********************************/
IF	@intNextYearMode = 1
	BEGIN
		UPDATE PC
		SET		PayCycleID = NYS.PayCycleID
		FROM 	PersonsCampus PC
		INNER JOIN	NextYearSalariesCampus NYS 
				ON PC.PersonsID = NYS.PersonsID

		UPDATE PSVC
		SET		[Salary1Value] = NYS.[Salary1Value],
				[Salary2Value] = NYS.[Salary2Value],
				[Salary3Value] = NYS.[Salary3Value],
				[Salary4Value] = NYS.[Salary4Value],
				[Salary5Value] = NYS.[Salary5Value],
				[Salary6Value] = NYS.[Salary6Value],
				[Salary7Value] = NYS.[Salary7Value]
		FROM 	PersonSalaryValueCampus PSVC
		INNER JOIN NextYearSalariesCampus NYS 
				ON PSVC.PersonsID = NYS.PersonsID
				
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END

	END
	
	

/*********************************
PersonsCampus Field corrections
**********************************/
UPDATE	DO
SET		SSN 				= CASE WHEN LEN(LTRIM(RTRIM(SSN))) = 0 THEN NULL
								ELSE SSN
								END,
		HomePhone 			= CASE WHEN LEN(LTRIM(RTRIM(HomePhone))) = 0 THEN NULL
								ELSE HomePhone
								END,
		WorkPhone 			= CASE WHEN LEN(LTRIM(RTRIM(WorkPhone))) = 0 THEN NULL
								ELSE WorkPhone
								END,
		CellularPhone		= CASE WHEN LEN(LTRIM(RTRIM(CellularPhone))) = 0 THEN NULL
								ELSE CellularPhone
								END,
		Fax					= CASE WHEN LEN(LTRIM(RTRIM(Fax))) = 0 THEN NULL
								ELSE Fax
								END
FROM	PersonsCampus DO
WHERE	mapJobsID = @intJobsID


/***
DependentsCampus Field corrections
***/
UPDATE	DO
SET		eeGenderID 			= 	CASE 
									WHEN eeGenderID = -1 THEN 0
									ELSE eeGenderID
								END,
		eeMaritalStatusID	= 	CASE 
									WHEN eeMaritalStatusID = -1 THEN 0
									ELSE eeMaritalStatusID
									END,
		eeDependentStatusID	= 	CASE 
									WHEN eeDependentStatusID = -1 THEN 1
									ELSE eeDependentStatusID
								END,
		eeSalutationID 		= 	CASE 
									WHEN eeSalutationID = -1 THEN 0
									ELSE eeSalutationID
									END,
		SSN 				= 	CASE 
									WHEN LEN(LTRIM(RTRIM(SSN))) = 0 THEN NULL
									ELSE SSN
								END,
		HomePhone 			= 	CASE 
									WHEN LEN(LTRIM(RTRIM(HomePhone))) = 0 THEN NULL
									ELSE HomePhone
								END,
		WorkPhone 			= 	CASE 
									WHEN LEN(LTRIM(RTRIM(WorkPhone))) = 0 THEN NULL
									ELSE WorkPhone
								END,
		[Address] 			= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [Address]
								END,
		[Address2] 			= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [Address2]
								END,
		[City] 				= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [City]
								END,
		[State] 			= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [State]
								END,
		[Zip] 				= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [Zip]
								END
FROM	DependentsCampus DO
WHERE	[mapJobsID] = @intJobsID

/***
DependentsAdditionalInfoCampus Field corrections
***/
UPDATE	DO
SET		[EmpAddress] 			= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpAddress]
								END,
		[EmpAddress1] 			= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpAddress1]
								END,
		[EmpCity] 				= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpCity]
								END,
		[EmpState] 			= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpState]
								END,
		[EmpZip] 				= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpZip]
								END
FROM	DependentsAdditionalInfoCampus DO
WHERE	[mapJobsID] = @intJobsID

/***
PersonCoverageCampus Field corrections
***/
UPDATE	DO
SET		PseudoSSN = CASE 
						WHEN LEN(LTRIM(RTRIM(PseudoSSN))) = 0 THEN NULL
						ELSE PseudoSSN
					END,
		PCPName1 = 	CASE 
						WHEN LEN(LTRIM(RTRIM(PCPName1))) = 0 THEN NULL
						ELSE PCPName1
					END,
		PCPName2 = CASE 
						WHEN LEN(LTRIM(RTRIM(PCPName2))) = 0 THEN NULL
						ELSE PCPName2
					END
FROM	PersonCoverageCampus DO
WHERE	mapJobsID = @intJobsID

/**
DependentCoverageCampus the Psuedo SSN, and the PCP info
**/
UPDATE	DO
SET		PseudoSSN = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PseudoSSN))) = 0 THEN NULL
				ELSE PseudoSSN
			END,
		PCPName1 = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PCPName1))) = 0 THEN NULL
				ELSE PCPName1
			END,
		PCPName2 = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PCPName2))) = 0 THEN NULL
				ELSE PCPName2
			END
FROM	DependentCoverageCampus DO
WHERE	mapJobsID = @intJobsID

/*********************************
	Remove Coverage Records for Terminated Products/Options
**********************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NoTermProdOpt', @varReturn OUTPUT

IF	ISNULL(@varReturn,0) = 1
	BEGIN

		/*********************************
			PersonCoverage
		**********************************/
		DELETE PC
		FROM PersonCoverageCampus PC
				INNER JOIN  camProducts PROD 	
						ON 		PROD.EmployersID 		= 	PC.EmployersID
						AND		PROD.ProductsID 		= 	PC.ProductsID
				INNER JOIN  camOptions OPT
			 			ON 		OPT.EmployersID 		= 	PC.EmployersID
			 			AND		OPT.OptionsID 			= 	PC.OptionsID
		WHERE	PC.[mapJobsID] = @intJobsID
		AND	(
		
				( 
						PROD.ProductTerminationDate IS NOT NULL
					AND	PROD.ProductTerminationDate <= GetDate()
					AND	PROD.GrandFatherProductFlag != 1
				)
			OR
				(
						OPT.OptionTerminationDate IS NOT NULL
					AND	OPT.OptionTerminationDate <= GETDATE()
					AND	OPT.GrandFatherOptionFlag != 1
				)
		
			)
		
		/*********************************
			DependentCoverage
		**********************************/
		DELETE DC
		FROM DependentCoverageCampus DC
				INNER JOIN	PersonCoverageCampus PC
						ON		PC.[mapJobsID] 			= DC.[mapJobsID]
						AND 	PC.[PersonsCoverageID] 	= DC.[PersonsCoverageID]
					INNER JOIN  camProducts PROD 	
						ON 		PROD.EmployersID 		= 	DC.EmployersID
						AND		PROD.ProductsID 		= 	PC.ProductsID
				INNER JOIN  camOptions OPT
			 			ON 		OPT.EmployersID 		= 	DC.EmployersID
			 			AND		OPT.OptionsID 			= 	PC.OptionsID
		WHERE	PC.[mapJobsID] = @intJobsID
		AND	(
		
				( 
						PROD.ProductTerminationDate IS NOT NULL
					AND	PROD.ProductTerminationDate <= GetDate()
					AND	PROD.GrandFatherProductFlag != 1
				)
			OR
				(
						OPT.OptionTerminationDate IS NOT NULL
					AND	OPT.OptionTerminationDate <= GETDATE()
					AND	OPT.GrandFatherOptionFlag != 1
				)
		
			)		
		
	END

	
	
/*********************************
	Next Year pulls, Replace Beneficiary Percentages in BeneficiaryCoveragePercentsCampus with NextYearBenCvgPerCampus
**********************************/
IF	@intNextYearMode = 1
	BEGIN
	
		DELETE FROM BeneficiaryCoveragePercentsCampus
		
		INSERT 	INTO BeneficiaryCoveragePercentsCampus
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsID],
			[CampusPersonsID],
			[DependentsID],
			[CampusDependentsID],
			[ProductsID],
			[EmployersID],
			[IsPrimary],
			[Percentage],
			[AssignmentDate],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
		SELECT 	 
			BCP.[mapEmployersID], 
			BCP.[mapJobsID],
			BCP.[mapFileLoadLogID],
			BCP.[PersonsID],
			Null,
			BCP.[DependentsID],
			Null,
			BCP.[ProductsID],
			BCP.[EmployersID],
			BCP.[IsPrimary],
			BCP.[Percentage],
			BCP.[AssignmentDate],
			BCP.[EmployerKey],
			BCP.[DataChangeDate],
			BCP.[AuditLogonID],
			Null
		FROM NextYearBenCvgPerCampus BCP
			
				
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END

	END
	
	
	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error updating PersonSalaryValue'
			WHEN 2 THEN 'Error updating PlanYearStartDates'
			WHEN 3 THEN 'Error Inserting camProducts from camNextYearProducts'
			WHEN 4 THEN 'Error Inserting camOptions from camNextYearOptions'
			WHEN 5 THEN 'Error Inserting camPayCycle from camNextYearPayCycle'
			WHEN 6 THEN 'Error Inserting camPayCalendar from camNextPayCalendar'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
