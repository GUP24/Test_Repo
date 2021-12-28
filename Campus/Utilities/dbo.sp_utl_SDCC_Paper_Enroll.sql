if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_utl_SDCC_Paper_Enroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_SDCC_Paper_Enroll]
GO


CREATE PROCEDURE [dbo].[sp_utl_SDCC_Paper_Enroll]
		(	
			@intEmployersID		as int,
			@intJobsID 			as int
		)

AS

/******************************************************************
Purpose :	This Proc will load Census data into Campus using Bulk update

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			02/09/2005

History:	Tables to be loaded
				AppDependentCoverage50					Done


			Thuy Bui	06/20/2005	6.6

FieldID	FieldName					Table
	1	PersonsID					Persons
	2	PersonsCoverageID			Max of PersonCoverage, AppPersonCoverage and PendingPersCoverage
	3	AppPersonRecordID			AppPersonCoverage
	4	PendingPersRecordID			PendingPersCoverage
	5	PersonsCoverageID			Max of NextYearPersonCoverage and NextYearPendingPersCoverage
	6	DependentsID				Dependents
	7	DependentCoveragesID		Max of DependentCoverage and AppDependentCoverage
	8	AppDepRecordID				AppDependentCoverage
	9	DependentCoveragesID		NextYearDependentCoverage
	10	PersonCOBCoverageID			PersonCOBCoverage
	11	TableRecordID				PersonDependentCOBRACoverage
	12	RejectedID					RejectedAppDependentCoverage
	13	RejectedAppID				RejectedAppPersonCoverage
	14	RejectedID					RejectedNYPendingPersCoverage
	15	RejectedID					RejectedPendingPersCoverage


Notes:		
			1) We need to make sure to insert history information for tables that we disabled the triggers.
			2) Logon creation is different for each client.

Sample:
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
DECLARE	@intEmployersID as 	int, 
		@intJobsID 		as 	int,
		@intScub		as	int,
		@intCreateLogon as	int

SELECT	@intEmployersID = xx, 
		@intJobsID 		= xxx,
		@intScub 		= 1,
		@intCreateLogon = 1
*/


/******************************************************************
		Add MAX(PersonsID) to CampusPersonsID in Persons50 for records 
		that are going to be inserted
*******************************************************************/
DECLARE	@FieldID 		int,
		@Range 			int,
		@AuditLogonID 	int,
		@StartID 		int,
		@EndID 			int

DECLARE	@iMaxPersonID	int

SELECT	@FieldID 		= 1,
		@Range 			= 1,
		@AuditLogonID 	= -99,
		@StartID 		= 0,
		@EndID 			= 0


SET		@Range = 
			(
				select	count(*)
				from	AppPersonCoverage50
				where	changeflag = 's'
			)


IF @Range > 0
	BEGIN
		/******************************************************************
				Set up AppPersonRecordID,  CampusPersonsCoverageID in 
				AppPersonCoverage50 for records that are going to be inserted 
				starting with 1.
		*******************************************************************/
		create table #tmp1
			  (
				[id_num] 			int 	IDENTITY(1, 1),
				[CampusPersonsID]	int,
				[ProductsID]		int
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 94

				GOTO ERRORHANDLER
			END


		PRINT	'create table #tmp1'

		INSERT	INTO #tmp1
				(
					[CampusPersonsID],
					[ProductsID]
				)

		SELECT	APC.[CampusPersonsID],
				APC.[ProductsID]
		FROM	AppPersonCoverage50 AS APC
		WHERE	APC.[mapJobsID] = @intJobsID
		ORDER BY
				[CampusPersonsID],
				[ProductsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 95

				GOTO ERRORHANDLER
			END


		PRINT	'INSERT	INTO #tmp1'


		DECLARE	@iMaxPCID		int
		DECLARE	@iMaxAppPCID	int


		EXEC dbo.stp_S_NewID	@FieldID 			= 	3,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxAppPCID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 33

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get @iMaxAppPCID'


		EXEC dbo.stp_S_NewID	@FieldID 			= 	5,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxPCID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 96

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get @iMaxPCID'


		/*
		SELECT 	@iMaxAppPCID = MAX(AppPersonRecordID) + 1
		FROM 	AppPersonCoverage			

		EXEC [stp_MaxPersonCoverageID_CYSave] @iMaxPCID OUTPUT

		PRINT	'stp_MaxPersonCoverageID_CYSave	@iMaxPCID'
		*/

		UPDATE	APC
		SET		[AppPersonRecordID] 		= 	t.[id_num] + @iMaxAppPCID,
				[CampusPersonsCoverageID] 	= 	t.[id_num] + @iMaxPCID
		FROM	AppPersonCoverage50 AS APC
				INNER JOIN #tmp1 AS t	ON	t.[CampusPersonsID]		=	APC.[CampusPersonsID]
										AND	t.[ProductsID]			=	APC.[ProductsID]
		WHERE	APC.[mapJobsID] = @intJobsID


		PRINT	'Update MaxPersonCoverageID'


		DROP TABLE #tmp1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 34

				GOTO ERRORHANDLER
			END


		PRINT	'DROP TABLE #tmp1'


		/************************************************************
				Insert the APPPERSONCOVERAGE Data into Campus
		************************************************************/
		/************************************************************
				Insert Data into  AppPersonCoverage
		************************************************************/
		INSERT	INTO AppPersonCoverage
				(
				[AppPersonRecordID],
				[PersonsCoverageID],
				[PersonsID],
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
				[GoalAmount],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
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
				[PendingFlag],
				[SaveOrder],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT  DISTINCT
						APC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						APC.[CampusPersonsCoverageID],                                      -- [PersonsCoverageID]
						APC.[CampusPersonsID],                                              -- [CampusPersonsID]
						APC.[ProductsID],                                                   -- [ProductsID]
						APC.[OptionsID],                                                    -- [OptionsID]
						APC.[EmployersID],                                                  -- [EmployersID]
						APC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						APC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						APC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						APC.[CoverageEndDate],                                              -- [CoverageEndDate]
						APC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						APC.[ProductStartDate],                                             -- [ProductStartDate]
						APC.[CarrierStartDate],                                             -- [CarrierStartDate]
						APC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						APC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						APC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						APC.[PseudoSSN],                                                    -- [PseudoSSN]
						APC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						APC.[eeEventID],                                                    -- [eeEventID]
						APC.[EventDate],                                                    -- [EventDate]
						APC.[PCPName1],                                                     -- [PCPName1]
						APC.[PCPName2],                                                     -- [PCPName2]
						APC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						APC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						APC.[AssignmentDate],                                               -- [AssignmentDate]
						APC.[GoalAmount],                                                   -- [GoalAmount]
						APC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						APC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						APC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						APC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						APC.[MonthlyPremium],                                               -- [MonthlyPremium]
						APC.[Volume],                                                       -- [Volume]
						APC.[EmployerKey],                                                  -- [EmployerKey]
						APC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						APC.[ApprovedBy],                                                   -- [ApprovedBy]
						APC.[ApprovalDate],                                                 -- [ApprovalDate]
						APC.[RejectionReason],                                              -- [RejectionReason]
						APC.[ProofDocument],                                                -- [ProofDocument]
						APC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						APC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						APC.[Rate],                                                         -- [Rate]
						APC.[RatePer],                                                      -- [RatePer]
						APC.[PendingFlag],                                                  -- [PendingFlag]
						1,                                                    				-- [SaveOrder]
						APC.[TaxFlag],                                                      -- [TaxFlag]
						APC.[BillingCode],                                                  -- [BillingCode]
						APC.[ReasonID],                                                     -- [ReasonID]
						APC.[ReasonText],                                                   -- [ReasonText]
						APC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						GETDATE(),                                               -- [DataChangeDate]
						APC.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	AppPersonCoverage50 AS APC
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	APC.[mapJobsID]
													AND	P.[EmployersID]	=	APC.[EmployersID]
													AND	P.[PersonsID]	=	APC.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE   APC.[mapJobsID] = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 40

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted AppPersonCoverage'


		/************************************************************
				Mark AppPersonCoverage50 record as inserted
		************************************************************/
		UPDATE	APC
		SET		[ChangeFlag] = 'I'
		FROM	AppPersonCoverage50 AS APC
				INNER JOIN AppPersonCoverage AS PC	ON 	PC.[EmployersID]		=	APC.[EmployersID]
													AND	PC.[PersonsID]			=	APC.[CampusPersonsID]
													AND	PC.[AppPersonRecordID]	=	APC.[AppPersonRecordID]
													AND	PC.[PersonsCoverageID]	=	APC.[CampusPersonsCoverageID]
		WHERE   APC.[mapJobsID] = @intJobsID
		AND		ISNULL(APC.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		PRINT	'Mark AppPersonCoverage50 record as inserted'
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! There was a Problem Update ChangeFlag in Persons50 to ''S''.'
			WHEN 2 	THEN 'Error! There was a Problem Executing stp_S_NewID for PersonsID.'
			WHEN 3 	THEN 'Error! There was a Problem Set up CampusPersonsID in Persons50 for records that are going to be inserted starting with 1.'
			WHEN 4 	THEN 'Error! There was a Problem Disable all trigger on Persons.'
			WHEN 5 	THEN 'Error! There was a Problem Insert the PERSON Data into Campus.'
			WHEN 6 	THEN 'Error! There was a Problem Enable all trigger on Persons.'
			WHEN 7 	THEN 'Error! There was a Problem Updating Person50.ChangeFlag to insert.'
			WHEN 8 	THEN 'Error! There was a Problem Updating CampusPersonsID PersonAdditionalInfo50.'
			WHEN 9 	THEN 'Error! There was a Problem Updating CampusPersonsID PersonInfoValue50.'
			WHEN 10	THEN 'Error! There was a Problem Updating CampusPersonsID PersonOrgDateValue50.'
			WHEN 11 THEN 'Error! There was a Problem Updating CampusPersonsID PersonOrgValue50.'
			WHEN 12 THEN 'Error! There was a Problem Updating CampusPersonsID PersonSalaryValue50'
			WHEN 13	THEN 'Error! There was a Problem Updating CampusPersonsID AppPersonCoverage50'
			WHEN 14	THEN 'Error! There was a Problem Updated CampusPersonsID PendingPersCoverage50'
			WHEN 15 THEN 'Error! There was a Problem Updated CampusPersonsID Dependents50'
			WHEN 16 THEN 'Error! There was a Problem Updated CampusPersonsID PersonCOBCoverage50'
			WHEN 17 THEN 'Error! There was a Problem Update CampusPersonsID PersonSalaryIllustration50'
			WHEN 18 THEN 'Error! There was a Problem Update CampusPersonsID BeneficiaryCoveragePercents50'
			WHEN 19 THEN 'Error! There was a Problem Update CampusPersonsID DependentCOBCoverage50.'
			WHEN 20 THEN 'Error! There was a Problem Update CampusPersonsID PersonsLevelCoverage50.'
			WHEN 21 THEN 'Error! There was a Problem Update CampusPersonsID NextYearSalaries50.'
			WHEN 22 THEN 'Error! There was a Problem Inserted PersonAdditionalInfo.'
			WHEN 23 THEN 'Error! There was a Problem Update PersonAdditionalInfo50.ChangeFlag to insert.'
			WHEN 24	THEN 'Error! There was a Problem Inserted PersonInfoValue.'
			WHEN 25	THEN 'Error! There was a Problem Update PersonInfoValue50.ChangeFlag to insert.'
			WHEN 26	THEN 'Error! There was a Problem Inserted PersonOrgDateValue.'
			WHEN 27	THEN 'Error! There was a Problem Update PersonOrgDateValue50.ChangeFlag to insert.'
			WHEN 28	THEN 'Error! There was a Problem Inserted PersonOrgValue.'
			WHEN 29	THEN 'Error! There was a Problem Update PersonOrgValue50.ChangeFlag to insert.'
			WHEN 30 THEN 'Error! There was a Problem Inserted PersonSalaryValue.'
			WHEN 31	THEN 'Error! There was a Problem Update PersonSalaryValue50.ChangeFlag to insert.'
			WHEN 32	THEN 'Error! There was a Problem Updated dual.'
			WHEN 33	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxAppPCID.'
			WHEN 34	THEN 'Error! There was a Problem Update MaxPersonCoverageID.'
			WHEN 35	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID & AppPersonRecordID for PendingPersCoverage50 table.'
			WHEN 36	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID & AppPersonRecordID for PendingPersCoverage50 table 2.'
			WHEN 37	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID & AppPersonRecordID for AppDependentCoverage50 table.'
			WHEN 38	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID for PersonsLevelCoverage50 table.'
			WHEN 39	THEN 'Error! There was a Problem Disable all trigger on AppPersonCoverage.'
			WHEN 40	THEN 'Error! There was a Problem Inserted AppPersonCoverage.'
			WHEN 41	THEN 'Error! There was a Problem Mark AppPersonCoverage50 record as inserted.'
			WHEN 42	THEN 'Error! There was a Problem Enable all trigger on AppPersonCoverage.'
			WHEN 43	THEN 'Error! There was a Problem stp_S_NewID Get MAX(DependentsID).'
			WHEN 44	THEN 'Error! There was a Problem DROP TABLE #tmp2.'
			WHEN 45	THEN 'Error! There was a Problem Disable all trigger on Dependents.'
			WHEN 46	THEN 'Error! There was a Problem Insert the Dependents50 Data into  Dependents.'
			WHEN 47	THEN 'Error! There was a Problem Enable all trigger on Dependents.'
			WHEN 48	THEN 'Error! There was a Problem Updated Dependents50.ChangeFlag to insert.'
			WHEN 49	THEN 'Error! There was a Problem Get UpdateNumber value.'
			WHEN 50	THEN 'Error! There was a Problem Inserted data into DependentsHistory.'
			WHEN 51	THEN 'Error! There was a Problem Update dual table.'
			WHEN 52	THEN 'Error! There was a Problem Update APPDEPENDENTCOVERAGE CampusDependentsID.'
			WHEN 53	THEN 'Error! There was a Problem Update BeneficiaryCoveragePercents50 CampusDependentsID.'
			WHEN 54	THEN 'Error! There was a Problem Update DependentsAdditionalInfo50 CampusDependentsID.'
			WHEN 55	THEN 'Error! There was a Problem Update DependentCOBCoverage50 CampusDependentsID.'
			WHEN 56	THEN 'Error! There was a Problem Inserted DependentsAdditionalInfo data.'
			WHEN 57	THEN 'Error! There was a Problem Updated DependentsAdditionalInfo50.ChangeFlag to insert.'
			WHEN 58	THEN 'Error! There was a Problem create table #tmp4.'
			WHEN 59	THEN 'Error! There was a Problem INSERT	INTO #tmp4.'
			WHEN 60 THEN 'Error! There was a Problem stp_S_NewID	Get iMaxDCID.'
			WHEN 61 THEN 'Error! There was a Problem stp_S_NewID	Get iMaxAppDepID.'
			WHEN 62	THEN 'Error! There was a Problem DROP TABLE #tmp4.'
			WHEN 64	THEN 'Error! There was a Problem Disable all trigger on AppDependentCoverage.'
			WHEN 65	THEN 'Error! There was a Problem Insert the AppDependentCoverage50 Data into  AppDependentCoverage.'
			WHEN 66	THEN 'Error! There was a Problem Updated AppDependentCoverage50.ChangeFlag to insert.'
			WHEN 67	THEN 'Error! There was a Problem INSERTED data for BeneficiaryCoveragePercents.'
			WHEN 68	THEN 'Error! There was a Problem INSERTED data for BeneficiaryCoveragePercents.'
			WHEN 69	THEN 'Error! There was a Problem Updated BeneficiaryCoveragePercents50.ChangeFlag to insert.'
			WHEN 70	THEN 'Error! There was a Problem INSERTED data for NextYearSalaries.'
			WHEN 71	THEN 'Error! There was a Problem Updated NextYearSalaries50.ChangeFlag to insert.'
			WHEN 72	THEN 'Error! There was a Problem create table #tmpppc.'
			WHEN 73	THEN 'Error! There was a Problem INSERT	INTO #tmpppc.'
			WHEN 74	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxPPCID.'
			WHEN 75	THEN 'Error! There was a Problem Update PendingPersRecordID.'
			WHEN 76	THEN 'Error! There was a Problem DROP TABLE #tmpppc.'
			WHEN 77	THEN 'Error! There was a Problem INSERTED data for PendingPersCoverage.'
			WHEN 78	THEN 'Error! There was a Problem Updated PendingPersCoverage50.ChangeFlag to insert.'
			WHEN 79	THEN 'Error! There was a Problem create table #tmpPCOB.'
			WHEN 80	THEN 'Error! There was a Problem INSERT	INTO #tmpPCOB.'
			WHEN 81	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxPCOBID.'
			WHEN 82	THEN 'Error! There was a Problem Update CampusPersonCOBCoverageID PersonCOBCoverage50.'
			WHEN 83	THEN 'Error! There was a Problem Update CampusPersonCOBCoverageID DependentCOBCoverage50.'
			WHEN 84	THEN 'Error! There was a Problem DROP TABLE #tmpPCOB.'
			WHEN 85	THEN 'Error! There was a Problem Inserted PersonCOBCoverage50 data.'
			WHEN 86	THEN 'Error! There was a Problem Updated PersonCOBCoverage50.ChangeFlag to insert.'
			WHEN 87	THEN 'Error! There was a Problem Inserted DependentCOBCoverage50 data.'
			WHEN 88	THEN 'Error! There was a Problem Inserted DependentCOBCoverage50 data'
			WHEN 89	THEN 'Error! There was a Problem Updated DependentCOBCoverage50.ChangeFlag to insert.'
			WHEN 90	THEN 'Error! There was a Problem Inserted PersonsLevelCoverage data.'
			WHEN 91	THEN 'Error! There was a Problem Updated PersonsLevelCoverage50.ChangeFlag to insert.'
			WHEN 92	THEN 'Error! There was a Problem Create Logon.'
			WHEN 93	THEN 'Error! There was a Problem Inserted PersonsHistory.'
			WHEN 94	THEN 'Error! There was a Problem create table #tmp1.'
			WHEN 95	THEN 'Error! There was a Problem INSERT	INTO #tmp1.'
			WHEN 96	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxPCID.'
			WHEN 97	THEN 'Error! There was a Problem create table #tmp2.'
			WHEN 98	THEN 'Error! There was a Problem INSERT	INTO #tmp2.'
			WHEN 99	THEN 'Error! There was a Problem UPDATE	Dependents50 CampusDependentsID.'
			WHEN 100 THEN 'Error! There was a Problem Update AppDepRecordID & CampusDependentCoveragesID for AppDependentCoverage50.'
			WHEN 101 THEN 'Error! There was a Problem Update AppDependentCoverage50 ChangeFlag.'
			WHEN 102 THEN 'Error! There was a Problem Update UserName & Password.'
			ELSE 'UNDEFINED ERROR!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

