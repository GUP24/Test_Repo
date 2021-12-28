CREATE PROCEDURE stage.sp_JobLogic_ICW_C12_Unum_Supplemental_Life
        (
		        @intEmployersID  as int,
		        @intJobsID    as int,
		        @intLogLoadID  as int,
		        @intTestMode  as int,
		        @intAuditMode  as int,
		        @intTrackChanges  as int
        )


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed 
			for ICW Unum Supplemental_Life from Campus to Unum iServices

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/17/2006		TD #1349 (BAEDI) and ITG #37427

History:	Gopala					06/19/2006		TD #1349 (BAEDI) and ITG #38250
			Added code to populate effective date.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 901
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_C12_Unum_Supplemental_Life]	@intEmployersID, 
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

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 901
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C12_Unum_Supplemental_Life'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

/***********************************************************
		Update Spouse Fields
***********************************************************/

UPDATE		DO
SET			[SpouseFirstName]	=	D.[FirstName],
			[SpouseGDR]			=	D.[eeGenderID],
			[SpouseDOB]			=	D.[DateOfBirth]	
FROM		DataOutICWC12UnumSupplementalLife DO
				INNER JOIN	Persons50 AS P	
								ON		P.[mapJobsID]	=	DO.[mapJobsID]
								AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN	Dependents50 as D
								ON		D.[mapJobsID]	=	DO.[mapJobsID]
								AND		D.[PersonsID]	=	P.[PersonsID]
								AND		D.[eeDependentRelationID] in (2, 8) 	-- 2 Spouse, 8 Domestic Partner
WHERE		DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Additional Mapping - Update Spouse Fields', 1



/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Signature Date
		Most recent Assignment date from Products 14,16,18
*************************************************************************/
CREATE TABLE #tmpAssignment
(
	PersonsID int,
	AssignmentDate datetime
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'CREATE TABLE #tmpAssignment', 1
	
/*************************************************************************
	Load Products 14, 16,18 into #tmpAssignment
*************************************************************************/	
INSERT INTO #tmpAssignment
SELECT DO.[PersonsID], Max(PC.[AssignmentDate]) as MaxAssignmentDate
FROM	DataOutICWC12UnumSupplementalLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 		=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID]		= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 		= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
WHERE	DO.[mapJobsID]	=	@intJobsID
AND	(
				(PROD.[EmployerKey] = '14' AND OPT.EmployerKey in ('1','2'))
			OR 
				(PROD.[EmployerKey] = '16' AND OPT.EmployerKey = '1')
			OR
				(PROD.[EmployerKey] = '18' AND OPT.EmployerKey = '1')
	)
GROUP BY
		DO.[PersonsID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Signature Date - Populate #tmpAssignment for Products 16,18', 1

/*************************************************************************
	Update Signature date with Maximum Assignment Date for Products 14,16,18
*************************************************************************/	
UPDATE		DO
SET			[SignatureDate] =	t.AssignmentDate
FROM		DataOutICWC12UnumSupplementalLife DO
				INNER JOIN	#tmpAssignment AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Signature Date - Update', 1
	
DROP TABLE #tmpAssignment	


/*************************************************************************
	Update effective date of salary change with OrgDate1
*************************************************************************	
 TD #1349
*/
UPDATE		DO
SET			[EffectiveDate] =	PO.OrgDate1
FROM		DataOutICWC12UnumSupplementalLife DO
				INNER JOIN PersonOrgDateValue50 AS PO
											ON		PO.[mapEmployersID] 	=	DO.[mapEmployersID]
											AND 	PO.[PersonsID] 			= 	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Effective Date - Update', 1


/*************************************************************************
	Spouse Coverage
*************************************************************************/	
UPDATE		DO
SET			[SpouseCoverage] = 
				CASE 
					WHEN 	OPT.[EmployerKey] = '1' THEN 'Y'
					ELSE  	'N'
				END
FROM		DataOutICWC12UnumSupplementalLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 			=	P.[mapJobsID] 
											AND		PC.[EmployersID] 		=	P.[EmployersID]
											AND 	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID]		= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 		= 	PC.[ProductsID]
											AND		PROD.[EmployerKey] 		= 	'16'
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]	
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Child Coverage
*************************************************************************/	
UPDATE		DO
SET			[ChildCoverage] = 
				CASE 
					WHEN 	OPT.[EmployerKey] = '1' THEN 'Y'
					ELSE  	'N'
				END
FROM		DataOutICWC12UnumSupplementalLife DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 			=	P.[mapJobsID] 
											AND		PC.[EmployersID] 		=	P.[EmployersID]
											AND 	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID]		= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 		= 	PC.[ProductsID]
											AND		PROD.[EmployerKey] 		= 	'18'
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]	
WHERE	DO.[mapJobsID] = @intJobsID


/***********************************************************
	Product Specific fields
	Employee Voluntary Life
	Product 14, Option 1 or 2
***********************************************************/

UPDATE	DO	
SET		[EEBenefitID]				=	'LM',
		[EEPlanCode]				=	'5.0AN1',
		[EEBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[EEBenefitQualifyingDate]	=	PC.[EventDate],
		[EEBenefitSignatureDate]	=	PC.[AssignmentDate],
		[EEBenefitTermDate]			=	PC.[CoverageEndDate],
		[EEBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutICWC12UnumSupplementalLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('14')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1', '2')
WHERE	DO.[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate Product Specific fields Product 14, Option 1 or 2', 1


/***********************************************************
	Product Specific fields
	Spouse Voluntary Life
	Product 16, Option 1 
***********************************************************/

UPDATE	DO	
SET		[SPBenefitID]				=	'LS',
		[SPPlanCode]				=	'5.0AN1',
		[SPBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[SPBenefitQualifyingDate]	=	PC.[EventDate],
		[SPBenefitSignatureDate]	=	PC.[AssignmentDate],
		[SPBenefitTermDate]			=	PC.[CoverageEndDate],
		[SPBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutICWC12UnumSupplementalLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('16')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate Product Specific fields Product 16, Option 1', 1


/***********************************************************
	Product Specific fields
	Child Voluntary Life
	Product 18, Option 1 
***********************************************************/

UPDATE	DO	
SET		[CHBenefitID]				=	'LC',
		[CHPlanCode]				=	'006U0M',
		[CHBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[CHBenefitQualifyingDate]	=	PC.[EventDate],
		[CHBenefitSignatureDate]	=	PC.[AssignmentDate],
		[CHBenefitTermDate]			=	PC.[CoverageEndDate],
		[CHBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutICWC12UnumSupplementalLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	=	'1'
WHERE	DO.[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate Product Specific fields Product 18, Option 1', 1


/***********************************************************
	Tobacco Flag Logic
***********************************************************/

UPDATE	DO	
SET		[Tobacco]				=	CASE
										WHEN OPT.[EmployerKey] = '2' THEN 'Y'
										WHEN OPT.[EmployerKey] in ('1','99') THEN 'N'
									END
FROM	DataOutICWC12UnumSupplementalLife	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
WHERE	DO.[mapJobsID] = @intJobsID

/*************************************************************************
BUSINESS RULE
*************************************************************************/
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'DOH',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'TermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'DOB',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SpouseDOB',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SpouseCoverage',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'EEBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'EEBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'EEBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'EEBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SPBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SPBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SPBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SPBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'CHBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'CHBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'CHBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'CHBenefitTermDate',	101

SET @varLogMsg = 'Business Rules'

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
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		/*********************************************
			Clear Product Specific Fields for Terminated records added back
			Track changes will be done on those fields seperately.
		*********************************************/
		UPDATE	DO
		SET		[EEBenefitID]					=	NULL,
				[EEPlanCode]					=	NULL,
				[EEBenefitEffectiveDate] 		=	NULL,
				[EEBenefitQualifyingDate]		=	NULL,
				[EEBenefitSignatureDate]		=	NULL,
				[EEBenefitTermDate]				=	NULL,
				[EEBenefitSelectionAmount]		=	NULL,
				[SPBenefitID]				=	NULL,
				[SPPlanCode]				=	NULL,
				[SPBenefitEffectiveDate] 	=	NULL,
				[SPBenefitQualifyingDate]	=	NULL,
				[SPBenefitSignatureDate]	=	NULL,
				[SPBenefitTermDate]			=	NULL,
				[SPBenefitSelectionAmount]	=	NULL,
				[CHBenefitID]				=	NULL,
				[CHPlanCode]					=	NULL,
				[CHBenefitEffectiveDate] 	=	NULL,
				[CHBenefitQualifyingDate]	=	NULL,
				[CHBenefitSignatureDate]		=	NULL,
				[CHBenefitTermDate]			=	NULL,
				[CHBenefitSelectionAmount]	=	NULL
		FROM	DataOutICWC12UnumSupplementalLife	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Clear Product Specific Fields for Terminated records added back', 1
		
		
		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/

		-- Product 14  EE Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag14',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 14,					-- CompareChanges 
													@intFileFormatsID		= 646,					-- mapFileFormatsID 
													@intTablesID			= 634,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 16  Spouse Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag16',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 16,					-- CompareChanges 
													@intFileFormatsID		= 646,					-- mapFileFormatsID 
													@intTablesID			= 634,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 18  Child Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag18',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 18,					-- CompareChanges 
													@intFileFormatsID		= 646,					-- mapFileFormatsID 
													@intTablesID			= 634,					-- mapTablesID	
													@intAddBackTerm			= 1

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Mark Product Specific Action Flags', 1					


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutICWC12UnumSupplementalLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EEBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag14',
									@intNeverUseEmployerKey = 1	

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutICWC12UnumSupplementalLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SPBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag16',
									@intNeverUseEmployerKey = 1	

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutICWC12UnumSupplementalLife',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CHBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag18',
									@intNeverUseEmployerKey = 1	

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records', 1										
		
		
		/**********************************************************************************************	
				Update Records added back from Archive to have most recent Demographic
				data and class
		**********************************************************************************************/
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[HireDate],
					Salary		=	PSV.[Salary1Value]
		FROM		DataOutICWC12UnumSupplementalLife	DO
					INNER JOIN Persons50 AS P				
															ON	P.[mapJobsID]		=	DO.[mapJobsID]
															AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
															ON	PSV.[mapJobsID]		=	P.[mapJobsID]
															AND	PSV.[EmployersID]	=	P.[EmployersID]
															AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
					
		/**********************************************************************************************	
			Spouse Records added back
		**********************************************************************************************/
		UPDATE		DO
		SET			[SpouseFirstName]	=	D.[FirstName],
					[SpouseGDR]			=	D.[eeGenderID],
					[SpouseDOB]			=	D.[DateOfBirth]	
		FROM		DataOutICWC12UnumSupplementalLife DO
					INNER JOIN	Persons50 AS P	
															ON		P.[mapJobsID]	=	DO.[mapJobsID]
															AND		P.[MapperID]	=	DO.[MapperID]
					INNER JOIN	Dependents50 as D
															ON		D.[mapJobsID]	=	DO.[mapJobsID]
															AND		D.[PersonsID]	=	P.[PersonsID]
															AND		D.[eeDependentRelationID] in (2,8)
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Records added back from Archive to have most recent Demographic data', 1										
		
		/*************************************************************************
			CONVERSION -- For Spouse Gender.
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'CONVERSION -- For Spouse Gender.', 1										

		
		
		/***********************************************************
			Populate the TermDate if all active coverages are termed
		***********************************************************/
		DECLARE @varEffectiveDateFieldNames as varchar(2000)
		DECLARE @varCoverageEndDateFieldNames as varchar(2000)

		SET		@varEffectiveDateFieldNames 	= 'EEBenefitEffectiveDate,SPBenefitEffectiveDate,CHBenefitEffectiveDate'
		SET		@varCoverageEndDateFieldNames 	= 'EEBenefitTermDate,SPBenefitTermDate,CHBenefitTermDate'

		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutICWC12UnumSupplementalLife',		-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															3,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate the TermDate if all active coverages are termed', 1																
		
		
		/***********************************************************
			Determine the Termination Reason, if any
		***********************************************************/

		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	CASE 
											WHEN P.[eePersonStatusID] = 1 THEN 'TE'
											WHEN P.[eePersonStatusID] = 2 THEN 'DT'
										END								
		FROM		DataOutICWC12UnumSupplementalLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 2)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #1', 1																

		
		-- Case #3, All Products 14, 16, 18 have Term dates (i.e. the TermDate is present but no other Term Reason
		UPDATE		DO
		SET			[TermReason]	=	'DC'
		FROM		DataOutICWC12UnumSupplementalLife DO
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #3', 1																


		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'DOH',			101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'DOB',			101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'SpouseDOB',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC12UnumSupplementalLife', 'TermDate',		101
		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format records added back from Archive', 1																
		
		
		/**********************************************************************************************	
						Do not send terms DataOut Records more than once
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutICWC12UnumSupplementalLife',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1

		
		/**********************************************************************************************	
				Send EE Coverage Records regardless of whether or not they change
		**********************************************************************************************/		

		UPDATE	DO
		SET		DO.[ActionFlag14] = 'C'
		FROM	DataOutICWC12UnumSupplementalLife DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag14] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Send EE Coverage Records regardless of whether or not they change', 1																
			
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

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

/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

UPDATE	DO
SET		[eEnroll2] = NULL
FROM	DataOutICWC12UnumSupplementalLife DO
WHERE	DO.[mapJobsID] = @intJobsID

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutICWC12UnumSupplementalLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutICWC12UnumSupplementalLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutICWC12UnumSupplementalLife DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	

		
SET @varLogMsg = 'Populate eEnroll2 on 1st record only'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
