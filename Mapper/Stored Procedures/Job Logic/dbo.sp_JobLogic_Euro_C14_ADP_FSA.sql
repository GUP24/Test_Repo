CREATE PROCEDURE [Stage].[sp_JobLogic_Euro_C14_ADP_FSA]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/28/2006

History:	Thuy Bui				01/11/2006		TD #941 - Payroll Cycle mapping change

			Thuy Bui				02/01/2006		TD #1031
													I've updated the mapping logic in field# 31, please update the interface.

													If OrgField6ID = N001 and BAFF = 50, then 24
													If OrgField6ID = N001 and BAFF = 70, then 52
													If OrgField6ID = N001 and BAFF = 90, then 26
													Else set to OrgField6ID
													
			Thuy Bui				02/13/2006		Document Revision # 2006.05
													Updated By: Sharon Sneed
													On: 02/10/2006
													Details: Changes highlighted in Green
													Updated mapping in field# 31 when Orgfield6=N001 to only set to 24 or 52 depending on Pay cycle code
													Updated mapping in field# 67 to be same as field# 31
													Updated mapping in field# 68 to be Orgcode1
													Updated mapping in field# 69 to be Orgcode5
													Updated Org table by removing Org 5 values 8DIR and 8PRT

			Thuy Bui				02/20/2006		TD #1031
													Sharon Sneed <ssneed>, 2/17/2006: Updated ISD - now version 2006.07 
													Changes to ISD are:
													Update mapping ED Record
													Field ID 44 Dependent Care Elig Date Position start 72 - Should be the greatest of Dependent Care (BAFF code=20) Coverage Change Date and Plan year start date
													Field ID 45 Health Care Elig Date Position start 80 - Should be the greatest of Health Care (BAFF code=19) Coverage Change Date and Plan year start date
													Update mapping EA Record
													Field ID 75 Plan Year Position start 32 - Should be the CCYY from the product plan year and not hard coded to 2006
													Field ID 79 Participation Plan Begin Date Position start 66 - Should be the greatest of Coverage Change Date for that product and Plan year start date for that product
													
			Thuy Bui				03/15/2006		TD #1163, Euro-C14-ADP FSA: New term date logic 
			
			Thuy Bui				06/12/2006		TD #1412, 
													Job FAILED -- Euro RSCG MVBMS Partners[45], Euro C14 ADP FSA[806]
													The conversion of a char data type to a datetime data type resulted in an out-of-range datetime value.
													
									07/27/2006		TD #1533 (BAEDI)
													Removed logic for the OrgField6 from fields 31,67 (PayrollCycle from EI table, OrgCode1Map from EO table)
													
			Thuy Bui				08/31/2006		TD #1611
													Document Revision # 2006.12
													Updated By: Eric Vaughn
													On: 8/30/2006
													Details: Updated fields #31 and 67 to map to nothing but OrgField6 (removed pay cycle criteria).

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 806
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C14_ADP_FSA]	@intEmployersID, 
												@intJobsID,
												@intLogLoadID,
												@intTestMode,
												@intAuditMode,
												@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 806
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C14_ADP_FSA'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/
UPDATE	DO
SET		[HealthCareEligDate] 				=	dbo.mapMaxDate(	CAST(PC.[CoverageChangeDate] AS datetime),
																CAST(PROD.[ProductPlanStartDate] AS datetime)
																),
		[HealthCareEligibilityIndicator]	=	'Y',
		[HealthCareIneligibleDate]			=	PC.[CoverageEndDate]
FROM	DataOutActivisionC09ADPFSAED AS DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'19'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[EmployerKey] 	= 	'5'
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[DependentCareEligDate] 			=	dbo.mapMaxDate(	CAST(PC.[CoverageChangeDate] AS datetime),
																CAST(PROD.[ProductPlanStartDate] AS datetime)
																),
		[DependentCareEligibilityIndicator]	=	'Y',
		[DependentCareIneligibleDate]		=	PC.[CoverageEndDate]
FROM	DataOutActivisionC09ADPFSAED AS DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'20'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[EmployerKey] 	= 	'5'
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		PayCycle Mapping
		Employee payroll company code and pay frequency.  Left justified. 
		If OrgField6ID = N001 then NbOfPayChecks
		Else set to OrgField6ID
*************************************************************************/
/*
UPDATE	DO
SET		[PayrollCycle] 	=
			CASE
				WHEN Pay.[EmployerKey] = '30' THEN '24'
				WHEN Pay.[EmployerKey] = '50' THEN '24'
				WHEN Pay.[EmployerKey] = '70' THEN '52'
			END
FROM	DataOutActivisionC09ADPFSAEI AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
--		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
--												AND	COrg.[OrgFieldID]	=	Org.[OrgField6ID]
WHERE	DO.[mapJobsID] = @intJobsID
*/


/*************************************************************************
		OrgCode1
		Employee payroll company code and pay frequency.  Left justified. 
		If OrgField6ID = N001 then NbOfPayChecks
		Else set to OrgField6ID
*************************************************************************/
/*
UPDATE	DO
SET		[OrgCode1] 	=
			CASE
				WHEN Pay.[EmployerKey] = '30' THEN '24'
				WHEN Pay.[EmployerKey] = '50' THEN '24'
				WHEN Pay.[EmployerKey] = '70' THEN '52'
			END
FROM	DataOutActivisionC09ADPFSAEO AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
--		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
--												AND	COrg.[OrgFieldID]	=	Org.[OrgField6ID]
WHERE	DO.[mapJobsID] = @intJobsID
*/


/*************************************************************************
		OrgCode2	--	carEuroC14OrgCode
*************************************************************************/
UPDATE	DO
SET		[OrgCode2] 	=	car.[OrgCode1]
FROM	DataOutActivisionC09ADPFSAEO AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
												AND	COrg.[OrgFieldID]	=	Org.[OrgField5ID]
		INNER JOIN carEuroC14OrgCode AS car		ON	car.[OrgField5]		=	COrg.[EmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		OrgCode3
*************************************************************************/
UPDATE	DO
SET		[OrgCode3] 	=	COrg.[EmployerKey]
FROM	DataOutActivisionC09ADPFSAEO AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
												AND	COrg.[OrgFieldID]	=	Org.[OrgField5ID]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'Zip', 			'-', '', 0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'WorkPhone', 		'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'WorkPhone', 		'(', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'WorkPhone', 		')', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'WorkPhone', 		' ', '', 0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'HomePhone', 		'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'HomePhone', 		'(', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'HomePhone', 		')', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'HomePhone', 		' ', '', 0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'FaxPhone', 		'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'FaxPhone', 		'(', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'FaxPhone', 		')', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'FaxPhone', 		' ', '', 0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'SocialSecurity', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAER', 'SocialSecurity', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEO', 'SocialSecurity', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEA', 'SocialSecurity', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'HireDate',					999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'Re-HireDate',					999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'TerminationDate',				999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'LOABeginDate',				999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'LOAEndDate',					999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',		999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'HealthCareEligDate',			999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'HealthCareIneligibleDate',	999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareIneligibleDate',	999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'TransitEligDate',				999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'TransitIneligDate',			999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'ParkingEligDate',				999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'ParkingIneligDate',			999, 	0


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEA', 'PlanYear',					112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEA', 'PlanBeginDate',				999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEA', 'PlanEndDate',					999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEA', 'EffectiveDate',				999, 	0


UPDATE	DO
SET		[Re-HireDate] 	=	NULL
FROM	DataOutActivisionC09ADPFSAED AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[HireDate], '') = ISNULL(DO.[Re-HireDate], '')


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
				Add back termed records from Archive
		**********************************************************************************************/
		INSERT	INTO DataOutActivisionC09ADPFSAED
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[SubscriberMapperID],
				[IsSubscriber],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[RecordType],
				[SocialSecurity],
				[EmployeeId],
				[StatusCode],
				[BirthDate],
				[HireDate],
				[Re-HireDate],
				[TerminationDate],
				[LOABeginDate],
				[LOAEndDate],
				[LOACode],
				[DependentCareEligDate],
				[HealthCareEligDate],
				[HealthCareIneligibleDate],
				[DependentCareIneligibleDate],
				[TransitEligDate],
				[TransitIneligDate],
				[ParkingEligDate],
				[ParkingIneligDate],
				[HealthCareEligibilityIndicator],
				[DependentCareEligibilityIndicator],
				[TransitEligibilityIndicator],
				[ParkingEligibilityIndicator],
				[StandardHours],
				[EmploymentStatusCode],
				[ProductBAFFCode],
				[OptionBAFFCode],
				[CoverageLevelBAFFCode],
				[AdditionalInformation],
				[CampusProductsID],
				[CampusOptionsID],
				[CampuseeCoverageLevelsID],
				[ProcessOrder],
				[IncludeInFile],
				[ArchiveData],
				[ErrorFlag],
				[ActionFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						@intLogLoadID,                                             -- [mapFileLoadLogID]
						--RecordID,                                                     -- [RecordID]
						B.[PersonsID],                                                    -- [PersonsID]
						B.[SubscriberMapperID],                                           -- [SubscriberMapperID]
						B.[IsSubscriber],                                                 -- [IsSubscriber]
						B.[PersonsMapperID],                                              -- [PersonsMapperID]
						B.[DependentsMapperID],                                           -- [DependentsMapperID]
						B.[MapperID],                                                     -- [MapperID]
						B.[RecordType],                                                   -- [RecordType]
						B.[SocialSecurity],                                               -- [SocialSecurity]
						B.[EmployeeId],                                                   -- [EmployeeId]
						B.[StatusCode],                                                   -- [StatusCode]
						B.[BirthDate],                                                    -- [BirthDate]
						B.[HireDate],                                                     -- [HireDate]
						B.[Re-HireDate],                                                  -- [Re-HireDate]
						dbo.mapGetLastDayOfCurrentMonth(
														CAST(
																LEFT(B.[TerminationDate], 2) + '/' +
																SUBSTRING(B.[TerminationDate], 3, 2) + '/' +
																RIGHT(B.[TerminationDate], 4)AS datetime
																)
														),	-- [TerminationDate]
						B.[LOABeginDate],                                                 -- [LOABeginDate]
						B.[LOAEndDate],                                                   -- [LOAEndDate]
						B.[LOACode],                                                      -- [LOACode]
						B.[DependentCareEligDate],                                        -- [DependentCareEligDate]
						B.[HealthCareEligDate],                                           -- [HealthCareEligDate]
						B.[HealthCareIneligibleDate],                                     -- [HealthCareIneligibleDate]
						B.[DependentCareIneligibleDate],                                  -- [DependentCareIneligibleDate]
						B.[TransitEligDate],                                              -- [TransitEligDate]
						B.[TransitIneligDate],                                            -- [TransitIneligDate]
						B.[ParkingEligDate],                                              -- [ParkingEligDate]
						B.[ParkingIneligDate],                                            -- [ParkingIneligDate]
						B.[HealthCareEligibilityIndicator],                               -- [HealthCareEligibilityIndicator]
						B.[DependentCareEligibilityIndicator],                            -- [DependentCareEligibilityIndicator]
						B.[TransitEligibilityIndicator],                                  -- [TransitEligibilityIndicator]
						B.[ParkingEligibilityIndicator],                                  -- [ParkingEligibilityIndicator]
						B.[StandardHours],                                                -- [StandardHours]
						B.[EmploymentStatusCode],                                         -- [EmploymentStatusCode]
						B.[ProductBAFFCode],                                              -- [ProductBAFFCode]
						B.[OptionBAFFCode],                                               -- [OptionBAFFCode]
						B.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
						B.[AdditionalInformation],                                        -- [AdditionalInformation]
						B.[CampusProductsID],                                             -- [CampusProductsID]
						B.[CampusOptionsID],                                              -- [CampusOptionsID]
						B.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
						B.[ProcessOrder],                                                 -- [ProcessOrder]
						B.[IncludeInFile],                                                -- [IncludeInFile]
						B.[ArchiveData],                                                  -- [ArchiveData]
						NULL,                                                           -- [ErrorFlag]
						'T'                                                            -- [ActionFlag]
				FROM 	DataOutActivisionC09ADPFSAED AS A 
						RIGHT JOIN ArchiveDataOutActivisionC09ADPFSAED AS B	ON 	A.[mapJobsID] 	= 	B.[mapJobsID]
																			AND A.[MapperID] 	= 	B.[MapperID]
																			--AND ISNULL(A.[ProductBAFFCode], '') 	= 	ISNULL(B.[ProductBAFFCode], '')
				WHERE 	B.[mapJobsID] = @intJobsID
				AND		A.[MapperID] IS NULL
				)


				/************************************************************
						Insert the Data into  -- DataOutActivisionC09ADPFSAEI --
				************************************************************/
				INSERT	INTO DataOutActivisionC09ADPFSAEI
						(
						[mapEmployersID],
						[mapJobsID],
						[mapFileLoadLogID],
						--[RecordID],
						[PersonsID],
						[SubscriberMapperID],
						[IsSubscriber],
						[PersonsMapperID],
						[DependentsMapperID],
						[MapperID],
						[RecordType],
						[SocialSecurity],
						[EmployeeId],
						[NameSuffix],
						[FirstName],
						[MiddleName],
						[LastName],
						[Street1],
						[Street2],
						[City],
						[State],
						[Zip],
						[Country],
						[WorkPhone],
						[HomePhone],
						[FaxPhone],
						[EmailAddress],
						[ProcessHold],
						[KeyEmployee],
						[HighlyCompensated],
						[PayrollCycle],
						[EmployeePIN],
						[ProductBAFFCode],
						[OptionBAFFCode],
						[CoverageLevelBAFFCode],
						[AdditionalInformation],
						[CampusProductsID],
						[CampusOptionsID],
						[CampuseeCoverageLevelsID],
						[ProcessOrder],
						[IncludeInFile],
						[ArchiveData],
						[ErrorFlag],
						[ActionFlag]
						)
						(
						SELECT 	DISTINCT
								@intEmployersID,                                               -- [mapEmployersID]
								@intJobsID,                                                    -- [mapJobsID]
								@intLogLoadID,                                             -- [mapFileLoadLogID]
								--RecordID,                                                     -- [RecordID]
								ADOEI.[PersonsID],                                                    -- [PersonsID]
								ADOEI.[SubscriberMapperID],                                           -- [SubscriberMapperID]
								ADOEI.[IsSubscriber],                                                 -- [IsSubscriber]
								ADOEI.[PersonsMapperID],                               -- [PersonsMapperID]
								ADOEI.[DependentsMapperID],                                           -- [DependentsMapperID]
								ADOEI.[MapperID],                                                     -- [MapperID]
								ADOEI.[RecordType],                                                   -- [RecordType]
								ADOEI.[SocialSecurity],                                               -- [SocialSecurity]
								ADOEI.[EmployeeId],                                                   -- [EmployeeId]
								ADOEI.[NameSuffix],                                                   -- [NameSuffix]
								ADOEI.[FirstName],                                                    -- [FirstName]
								ADOEI.[MiddleName],                                                   -- [MiddleName]
								ADOEI.[LastName],                                                     -- [LastName]
								ADOEI.[Street1],                                                      -- [Street1]
								ADOEI.[Street2],                                                      -- [Street2]
								ADOEI.[City],                                                         -- [City]
								ADOEI.[State],                                                        -- [State]
								ADOEI.[Zip],                                                          -- [Zip]
								ADOEI.[Country],                                                      -- [Country]
								ADOEI.[WorkPhone],                                                    -- [WorkPhone]
								ADOEI.[HomePhone],                                                    -- [HomePhone]
								ADOEI.[FaxPhone],                                                     -- [FaxPhone]
								ADOEI.[EmailAddress],                                                 -- [EmailAddress]
								ADOEI.[ProcessHold],                                                  -- [ProcessHold]
								ADOEI.[KeyEmployee],                                                  -- [KeyEmployee]
								ADOEI.[HighlyCompensated],                                            -- [HighlyCompensated]
								CASE
									WHEN ADOEI.[PayrollCycle] IN ('24', '52', '26') THEN CORG.[EmployerKey] + ADOEI.[PayrollCycle]
									ELSE ADOEI.[PayrollCycle]
								END,                                                 -- [PayrollCycle]
								ADOEI.[EmployeePIN],                                                  -- [EmployeePIN]
								ADOEI.[ProductBAFFCode],                                              -- [ProductBAFFCode]
								ADOEI.[OptionBAFFCode],                                               -- [OptionBAFFCode]
								ADOEI.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
								ADOEI.[AdditionalInformation],                                        -- [AdditionalInformation]
								ADOEI.[CampusProductsID],                                             -- [CampusProductsID]
								ADOEI.[CampusOptionsID],                                              -- [CampusOptionsID]
								ADOEI.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
								ADOEI.[ProcessOrder],                                                 -- [ProcessOrder]
								ADOEI.[IncludeInFile],                                                -- [IncludeInFile]
								ADOEI.[ArchiveData],                                                  -- [ArchiveData]
								NULL,                                                           -- [ErrorFlag]
								'T'                                                            -- [ActionFlag]
						FROM 	DataOutActivisionC09ADPFSAED AS DOEDT
								INNER JOIN ArchiveDataOutActivisionC09ADPFSAEI AS ADOEI	ON	ADOEI.[mapJobsID]	=	DOEDT.[mapJobsID]
																						AND	ADOEI.[MapperID]	=	DOEDT.[MapperID]
								INNER JOIN Persons50 P 									ON	DOEDT.[mapJobsID]	=	P.[mapJobsID]
																						AND	DOEDT.[PersonsID]	=	P.[PersonsID]
								LEFT JOIN PersonOrgValue50 	AS ORG						ON 	ORG.[EmployersID]	= 	P.[EmployersID]
																						AND	ORG.[PersonsID] 	= 	P.[PersonsID]
								LEFT JOIN camOrgFieldsValues31 AS CORG					ON	CORG.[EmployersID] 	= 	ORG.[EmployersID]
																						AND	CORG.[OrgFieldID] 	= 	ORG.[OrgField6ID]
						WHERE	DOEDT.[mapJobsID] = @intJobsID
						AND		DOEDT.[ErrorFlag] IS NULL
						AND		DOEDT.[ActionFlag] = 'T'
						)


				/************************************************************
						Insert the Data into  -- DataOutActivisionC09ADPFSAER --
				************************************************************/
				INSERT	INTO DataOutActivisionC09ADPFSAER
						(
						[mapEmployersID],
						[mapJobsID],
						[mapFileLoadLogID],
						--[RecordID],
						[PersonsID],
						[SubscriberMapperID],
						[IsSubscriber],
						[PersonsMapperID],
						[DependentsMapperID],
						[MapperID],
						[RecordType],
						[SocialSecurity],
						[EmployeeId],
						[PaymentType],
						[DFIAccount],
						[DFIIdentification],
						[ProductBAFFCode],
						[OptionBAFFCode],
						[CoverageLevelBAFFCode],
						[AdditionalInformation],
						[CampusProductsID],
						[CampusOptionsID],
						[CampuseeCoverageLevelsID],
						[ProcessOrder],
						[IncludeInFile],
						[ArchiveData],
						[ErrorFlag],
						[ActionFlag]
						)
						(
						SELECT 	DISTINCT
								@intEmployersID,                                               -- [mapEmployersID]
								@intJobsID,                                                    -- [mapJobsID]
								@intLogLoadID,                                             -- [mapFileLoadLogID]
								--RecordID,                                                     -- [RecordID]
								ADOER.[PersonsID],                                                    -- [PersonsID]
								ADOER.[SubscriberMapperID],                                           -- [SubscriberMapperID]
								ADOER.[IsSubscriber],                                                 -- [IsSubscriber]
								ADOER.[PersonsMapperID],                                              -- [PersonsMapperID]
								ADOER.[DependentsMapperID],                                           -- [DependentsMapperID]
								ADOER.[MapperID],                                                     -- [MapperID]
								ADOER.[RecordType],                                                   -- [RecordType]
								ADOER.[SocialSecurity],                                               -- [SocialSecurity]
								ADOER.[EmployeeId],                                                   -- [EmployeeId]
								ADOER.[PaymentType],                                                  -- [PaymentType]
								ADOER.[DFIAccount],                                                   -- [DFIAccount]
								ADOER.[DFIIdentification],                                            -- [DFIIdentification]
								ADOER.[ProductBAFFCode],                                              -- [ProductBAFFCode]
								ADOER.[OptionBAFFCode],                                               -- [OptionBAFFCode]
								ADOER.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
								ADOER.[AdditionalInformation],                                        -- [AdditionalInformation]
								ADOER.[CampusProductsID],                                             -- [CampusProductsID]
								ADOER.[CampusOptionsID],                                              -- [CampusOptionsID]
								ADOER.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
								ADOER.[ProcessOrder],                                                 -- [ProcessOrder]
								ADOER.[IncludeInFile],                                                -- [IncludeInFile]
								ADOER.[ArchiveData],                                                  -- [ArchiveData]
								NULL,                                                           -- [ErrorFlag]
								'T'                                                            -- [ActionFlag]
						FROM 	DataOutActivisionC09ADPFSAED AS DOEDT
								INNER JOIN ArchiveDataOutActivisionC09ADPFSAER AS ADOER	ON	ADOER.[mapJobsID]	=	DOEDT.[mapJobsID]
																						AND	ADOER.[MapperID]	=	DOEDT.[MapperID]
						WHERE	DOEDT.[mapJobsID] = @intJobsID
						AND		DOEDT.[ErrorFlag] IS NULL
						AND		DOEDT.[ActionFlag] = 'T'
						)


				/************************************************************
						Insert the Data into  -- DataOutActivisionC09ADPFSAEO --
				************************************************************/
				INSERT	INTO DataOutActivisionC09ADPFSAEO
						(
						[mapEmployersID],
						[mapJobsID],
						[mapFileLoadLogID],
						--[RecordID],
						[PersonsID],
						[SubscriberMapperID],
						[IsSubscriber],
						[PersonsMapperID],
						[DependentsMapperID],
						[MapperID],
						[RecordType],
						[SocialSecurity],
						[EmployeeId],
						[OrgCode1],
						[OrgCode2],
						[OrgCode3],
						[OrgCode4],
						[ProductBAFFCode],
						[OptionBAFFCode],
						[CoverageLevelBAFFCode],
						[AdditionalInformation],
						[CampusProductsID],
						[CampusOptionsID],
						[CampuseeCoverageLevelsID],
						[ProcessOrder],
						[IncludeInFile],
						[ArchiveData],
						[ErrorFlag],
						[ActionFlag]
						)
						(
						SELECT 	DISTINCT
								@intEmployersID,                                               -- [mapEmployersID]
								@intJobsID,                                                    -- [mapJobsID]
								@intLogLoadID,                                             -- [mapFileLoadLogID]
								--RecordID,                                                     -- [RecordID]
								ADOEO.[PersonsID],                                                    -- [PersonsID]
								ADOEO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
								ADOEO.[IsSubscriber],                                                 -- [IsSubscriber]
								ADOEO.[PersonsMapperID],                                              -- [PersonsMapperID]
								ADOEO.[DependentsMapperID],                                           -- [DependentsMapperID]
								ADOEO.[MapperID],                                                     -- [MapperID]
								ADOEO.[RecordType],                                                   -- [RecordType]
								ADOEO.[SocialSecurity],                                               -- [SocialSecurity]
								ADOEO.[EmployeeId],                                                   -- [EmployeeId]
								ADOEO.[OrgCode1],                                                     -- [OrgCode1]
								ADOEO.[OrgCode2],                                                     -- [OrgCode2]
								ADOEO.[OrgCode3],                                                     -- [OrgCode3]
								ADOEO.[OrgCode4],                                                     -- [OrgCode4]
								ADOEO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
								ADOEO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
								ADOEO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
								ADOEO.[AdditionalInformation],                                        -- [AdditionalInformation]
								ADOEO.[CampusProductsID],                                             -- [CampusProductsID]
								ADOEO.[CampusOptionsID],                                              -- [CampusOptionsID]
								ADOEO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
								ADOEO.[ProcessOrder],                                                 -- [ProcessOrder]
								ADOEO.[IncludeInFile],                                                -- [IncludeInFile]
								ADOEO.[ArchiveData],                                                  -- [ArchiveData]
								NULL,                                                           -- [ErrorFlag]
								'T'                                                            -- [ActionFlag]
						FROM 	DataOutActivisionC09ADPFSAED AS DOEDT
								INNER JOIN ArchiveDataOutActivisionC09ADPFSAEO AS ADOEO	ON	ADOEO.[mapJobsID]	=	DOEDT.[mapJobsID]
																						AND	ADOEO.[MapperID]	=	DOEDT.[MapperID]
						WHERE	DOEDT.[mapJobsID] = @intJobsID
						AND		DOEDT.[ErrorFlag] IS NULL
						AND		DOEDT.[ActionFlag] = 'T'
						)


				/************************************************************
						Insert the Data into  -- DataOutActivisionC09ADPFSAEA --
				************************************************************/
				INSERT	INTO DataOutActivisionC09ADPFSAEA
						(
						[mapEmployersID],
						[mapJobsID],
						[mapFileLoadLogID],
						--[RecordID],
						[PersonsID],
						[SubscriberMapperID],
						[IsSubscriber],
						[PersonsMapperID],
						[DependentsMapperID],
						[MapperID],
						[RecordType],
						[SocialSecurity],
						[EmployeeId],
						[PlanIdentifier],
						[PlanYear],
						[EEExpectedPerPayAmountPreTax],
						[ERExpectedPerPayAmount],
						[AnnualGoal],
						[PlanBeginDate],
						[PlanEndDate],
						[EffectiveDate],
						[NameOrganizationCode],
						[EEExpectedPerPayAmountPostTax],
						[ProductBAFFCode],
						[OptionBAFFCode],
						[CoverageLevelBAFFCode],
						[AdditionalInformation],
						[CampusProductsID],
						[CampusOptionsID],
						[CampuseeCoverageLevelsID],
						[ProcessOrder],
						[IncludeInFile],
						[ArchiveData],
						[ErrorFlag],
						[ActionFlag]
						)
						(
						SELECT 	DISTINCT
								@intEmployersID,                                               -- [mapEmployersID]
								@intJobsID,                                                    -- [mapJobsID]
								@intLogLoadID,                                             -- [mapFileLoadLogID]
								--RecordID,                                                     -- [RecordID]
								ADOEA.[PersonsID],                                                    -- [PersonsID]
								ADOEA.[SubscriberMapperID],                                           -- [SubscriberMapperID]
								ADOEA.[IsSubscriber],                                                 -- [IsSubscriber]
								ADOEA.[PersonsMapperID],                                              -- [PersonsMapperID]
								ADOEA.[DependentsMapperID],                                           -- [DependentsMapperID]
								ADOEA.[MapperID],                                                     -- [MapperID]
								ADOEA.[RecordType],                                                   -- [RecordType]
								ADOEA.[SocialSecurity],                                               -- [SocialSecurity]
								ADOEA.[EmployeeId],                                                   -- [EmployeeId]
								ADOEA.[PlanIdentifier],                                               -- [PlanIdentifier]
								ADOEA.[PlanYear],                                                     -- [PlanYear]
								ADOEA.[EEExpectedPerPayAmountPreTax],                                 -- [EEExpectedPerPayAmountPreTax]
								ADOEA.[ERExpectedPerPayAmount],                                       -- [ERExpectedPerPayAmount]
								ADOEA.[AnnualGoal],                                                   -- [AnnualGoal]
								ADOEA.[PlanBeginDate],                                                -- [PlanBeginDate]
								ADOEA.[PlanEndDate],                                                  -- [PlanEndDate]
								ADOEA.[EffectiveDate],                                                -- [EffectiveDate]
								ADOEA.[NameOrganizationCode],                                         -- [NameOrganizationCode]
								ADOEA.[EEExpectedPerPayAmountPostTax],                                -- [EEExpectedPerPayAmountPostTax]
								ADOEA.[ProductBAFFCode],                                              -- [ProductBAFFCode]
								ADOEA.[OptionBAFFCode],                                               -- [OptionBAFFCode]
								ADOEA.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
								ADOEA.[AdditionalInformation],                                        -- [AdditionalInformation]
								ADOEA.[CampusProductsID],                                             -- [CampusProductsID]
								ADOEA.[CampusOptionsID],                                              -- [CampusOptionsID]
								ADOEA.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
								ADOEA.[ProcessOrder],                                                 -- [ProcessOrder]
								ADOEA.[IncludeInFile],                                                -- [IncludeInFile]
								ADOEA.[ArchiveData],                                                  -- [ArchiveData]
								NULL,                                                           -- [ErrorFlag]
								'T'                                                            -- [ActionFlag]
						FROM 	DataOutActivisionC09ADPFSAED AS DOEDT
								INNER JOIN ArchiveDataOutActivisionC09ADPFSAEA AS ADOEA	ON	ADOEA.[mapJobsID]	=	DOEDT.[mapJobsID]
																						AND	ADOEA.[MapperID]	=	DOEDT.[MapperID]
						WHERE	DOEDT.[mapJobsID] = @intJobsID
						AND		DOEDT.[ErrorFlag] IS NULL
						AND		DOEDT.[ActionFlag] = 'T'
						)


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag',
									@intNeverUseEmployerKey = 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DependentCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag',
									@intNeverUseEmployerKey = 1


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		--	Send term once
		UPDATE	DOED
		SET		[ErrorFlag] = 1
		FROm	DataOutActivisionC09ADPFSAED AS DOED
				INNER JOIN ArchiveDataOutActivisionC09ADPFSAED AS ADOED	ON	ADOED.[mapJobsID]		=	DOED.[mapJobsID]
																		AND	ADOED.[MapperID]		=	DOED.[MapperID]
																		AND	ISNULL(ADOED.[HealthCareIneligibleDate], '')	=	ISNULL(DOED.[HealthCareIneligibleDate], '')
																		AND	ISNULL(ADOED.[DependentCareIneligibleDate], '')	=	ISNULL(DOED.[DependentCareIneligibleDate], '')
		WHERE	DOED.[mapJobsID] = @intJobsID
		AND		DOED.[ErrorFlag] IS NULL
		AND		(
					DOED.[HealthCareIneligibleDate]		IS NOT NULL	OR
					DOED.[DependentCareIneligibleDate]	IS NOT NULL	
				)


		UPDATE	DOEI
		SET		[ErrorFlag] = 1
		FROm	DataOutActivisionC09ADPFSAED AS DOED
				INNER JOIN DataOutActivisionC09ADPFSAEI AS DOEI	ON	DOEI.[mapJobsID]	=	DOED.[mapJobsID]
																AND	DOEI.[MapperID]		=	DOED.[MapperID]
																AND	DOEI.[ErrorFlag]	IS	NULL
		WHERE	DOED.[mapJobsID] = @intJobsID
		AND		DOED.[ErrorFlag] = 1


		UPDATE	DOER
		SET		[ErrorFlag] = 1
		FROm	DataOutActivisionC09ADPFSAED AS DOED
				INNER JOIN DataOutActivisionC09ADPFSAER AS DOER	ON	DOER.[mapJobsID]	=	DOED.[mapJobsID]
																AND	DOER.[MapperID]		=	DOED.[MapperID]
																AND	DOER.[ErrorFlag]	IS	NULL
		WHERE	DOED.[mapJobsID] = @intJobsID
		AND		DOED.[ErrorFlag] = 1


		UPDATE	DOEO
		SET		[ErrorFlag] = 1
		FROm	DataOutActivisionC09ADPFSAED AS DOED
				INNER JOIN DataOutActivisionC09ADPFSAEO AS DOEO	ON	DOEO.[mapJobsID]	=	DOED.[mapJobsID]
																AND	DOEO.[MapperID]		=	DOED.[MapperID]
																AND	DOEO.[ErrorFlag]	IS	NULL
		WHERE	DOED.[mapJobsID] = @intJobsID
		AND		DOED.[ErrorFlag] = 1


		UPDATE	DOEA
		SET		[ErrorFlag] = 1
		FROm	DataOutActivisionC09ADPFSAED AS DOED
				INNER JOIN DataOutActivisionC09ADPFSAEA AS DOEA	ON	DOEA.[mapJobsID]	=	DOED.[mapJobsID]
																AND	DOEA.[MapperID]		=	DOED.[MapperID]
																AND	DOEA.[ErrorFlag]	IS	NULL
		WHERE	DOED.[mapJobsID] = @intJobsID
		AND		DOED.[ErrorFlag] = 1


		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/*************************************************************************
		PayCycle Mapping
		Employee payroll company code and pay frequency.  Left justified. 
		If OrgField6ID = N001 then NbOfPayChecks
		Else set to OrgField6ID
*************************************************************************/
UPDATE	DO
SET		[PayrollCycle] 	=
			CASE
							WHEN Pay.[EmployerKey] = '30' THEN '24'
							WHEN Pay.[EmployerKey] = '50' THEN '24'
							WHEN Pay.[EmployerKey] = '70' THEN '52'
			END
FROM	DataOutActivisionC09ADPFSAEI AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
--		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
--												AND	COrg.[OrgFieldID]	=	Org.[OrgField6ID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
		OrgCode1
		Employee payroll company code and pay frequency.  Left justified. 
		If OrgField6ID = N001 then NbOfPayChecks
		Else set to OrgField6ID
*************************************************************************/
UPDATE	DO
SET		[OrgCode1] 	=
			CASE
										WHEN Pay.[EmployerKey] = '30' THEN '24'
										WHEN Pay.[EmployerKey] = '50' THEN '24'
										WHEN Pay.[EmployerKey] = '70' THEN '52'
			END
FROM	DataOutActivisionC09ADPFSAEO AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
--		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
--												AND	COrg.[OrgFieldID]	=	Org.[OrgField6ID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
		OrgCode2	--	carEuroC14OrgCode
*************************************************************************/
UPDATE	DO
SET		[OrgCode2] 	=	car.[OrgCode1]
FROM	DataOutActivisionC09ADPFSAEO AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
												AND	COrg.[OrgFieldID]	=	Org.[OrgField5ID]
		INNER JOIN carEuroC14OrgCode AS car		ON	car.[OrgField5]		=	COrg.[EmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
		OrgCode3
*************************************************************************/
UPDATE	DO
SET		[OrgCode3] 	=	COrg.[EmployerKey]
FROM	DataOutActivisionC09ADPFSAEO AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camPayCycle AS Pay			ON 	Pay.[EmployersID]	=	P.[EmployersID]
												AND	Pay.[PayCycleID] 	= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue50 AS Org		ON	Org.[EmployersID]	=	P.[EmployersID]
												AND	Org.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg	ON	COrg.[EmployersID]	=	Org.[EmployersID]
												AND	COrg.[OrgFieldID]	=	Org.[OrgField5ID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
		Populate Termination Date
*************************************************************************/

UPDATE	DO
SET		[TerminationDate] 	=	Convert(varchar,dbo.mapGetLastDayOfCurrentMonth(P.[TerminationDate]),112)
FROM	DataOutActivisionC09ADPFSAED AS DO
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]		=	P.[mapJobsID]
												AND	DO.[PersonsID]		=	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'TerminationDate',				999, 	0


/*************************************************************************
		Blank  HealthCareIneligibleDate if the Option is <> 5
*************************************************************************/
UPDATE	DO
SET		[HealthCareIneligibleDate] 	=	NULL
FROM	DataOutActivisionC09ADPFSAED AS DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'19'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[EmployerKey] 	!= 	'5'										
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL

/*************************************************************************
		Blank  DependentCareIneligibleDate if the Option is <> 5
*************************************************************************/
UPDATE	DO
SET		[DependentCareIneligibleDate] 	=	NULL
FROM	DataOutActivisionC09ADPFSAED AS DO
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	=	'20'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND	OPT.[ProductsID]	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[EmployerKey] 	!= 	'5'										
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/
/*************************************************************************
HEADER / TRAILER
*************************************************************************/
--	Purge the data for the load
DELETE
FROM	DataOutActivisionC09ADPFSATH
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutActivisionC09ADPFSATH --
************************************************************/
INSERT	INTO DataOutActivisionC09ADPFSATH
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordVersion],
		[Region],
		[DateProduced],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'VER021',                                                -- [RecordVersion]
				NULL,                                                       -- [Region]
				REPLACE(CONVERT(varchar, GETDATE(), 110), '-', ''),				-- [DateProduced]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--	Purge the data for the load
DELETE
FROM	DataOutActivisionC09ADPFSABH
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutActivisionC09ADPFSABH --
************************************************************/
INSERT	INTO DataOutActivisionC09ADPFSABH
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[CompanyCode],
		[BatchNumber],
		[WeekNumber],
		[PayrollNumber],
		[ClientId],
		[BadPayrollIndicator],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'BH',                                                   -- [RecordType]
				'0',                                                  -- [CompanyCode]
				'0',                                                  -- [BatchNumber]
				'0',                            -- [WeekNumber]
				'0',                                                -- [PayrollNumber]
				'23139',                                                     -- [ClientId]
				'N',                                          -- [BadPayrollIndicator]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--Purge the data for the load
DELETE
FROM	DataOutActivisionC09ADPFSABF
WHERE	mapJobsID = @intJobsID


DECLARE	@iTotERecord	int
DECLARE	@iTotARecord	int


SET	@iTotERecord = (
						SELECT	COUNT(*)
						FROM	DataOutActivisionC09ADPFSAEI
						WHERE	[mapJobsID] = @intJobsID
						AND		[ErrorFlag] IS NULL
					) +
					(
						SELECT	COUNT(*)
						FROM	DataOutActivisionC09ADPFSAED
						WHERE	[mapJobsID] = @intJobsID
						AND		[ErrorFlag] IS NULL
					) +
					(
						SELECT	COUNT(*)
						FROM	DataOutActivisionC09ADPFSAER
						WHERE	[mapJobsID] = @intJobsID
						AND		[ErrorFlag] IS NULL
					) +
					(
						SELECT	COUNT(*)
						FROM	DataOutActivisionC09ADPFSAEO
						WHERE	[mapJobsID] = @intJobsID
						AND		[ErrorFlag] IS NULL
					) 
	

SET	@iTotARecord = (
						SELECT	COUNT(*)
						FROM	DataOutActivisionC09ADPFSAEA
						WHERE	[mapJobsID] = @intJobsID
						AND		[ErrorFlag] IS NULL
					) 


/************************************************************
		Insert the Data into  -- DataOutActivisionC09ADPFSABF --
************************************************************/
INSERT	INTO DataOutActivisionC09ADPFSABF
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[NumberofERecords],
		[NumberofARecords],
		[NumberofCRecords],
		[NumberofPRecords],
		[NumberofDRecords],
		[TotalvalueofCRecords],
		[TotalValueofPRecords],
		[NumberofLRecords],
		[TotalValueofLRecords],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'BF',                                                   -- [RecordType]
				CAST(@iTotERecord AS varchar),                                             -- [NumberofERecords]
				CAST(@iTotARecord AS varchar),                                             -- [NumberofARecords]
				'0',                                             -- [NumberofCRecords]
				'0',                                             -- [NumberofPRecords]
				'0',                                             -- [NumberofDRecords]
				'0',                                         -- [TotalvalueofCRecords]
				'0',                                         -- [TotalValueofPRecords]
				'0',                                             -- [NumberofLRecords]
				'0',                                         -- [TotalValueofLRecords]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--	Purge the data for the load
DELETE
FROM	DataOutActivisionC09ADPFSATF
WHERE	mapJobsID = @intJobsID


DECLARE	@iTotRecord	int


SET @iTotRecord = @iTotERecord + @iTotARecord + 2


/************************************************************
		Insert the Data into  -- DataOutActivisionC09ADPFSATF --
************************************************************/
INSERT	INTO DataOutActivisionC09ADPFSATF
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[TotalNumberofRecordsinFile],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,      -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'TF',                                                   -- [RecordType]
				CAST(@iTotRecord AS varchar),                                   -- [TotalNumberofRecordsinFile]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)





RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN