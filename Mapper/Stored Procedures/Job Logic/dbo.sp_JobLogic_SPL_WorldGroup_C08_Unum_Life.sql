CREATE PROCEDURE stage.sp_JobLogic_SPL_WorldGroup_C08_Unum_Life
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
			from SPL WorldGroup to Unum iServices.

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/27/2006		TD #1523 (BAEDI) and ITG #39198

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 67
SET		@intJobsID 			= 631
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SPL_WorldGroup_C08_Unum_Life]	@intEmployersID, 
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

DECLARE @varJobKeyValue			varchar(25)
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 67
	SET		@intJobsID 			= 631
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_TEMPLATE_Proprietary'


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
/***********************************************************
	Update Spouse Fields
***********************************************************/
SET @varLogMsg = 'Additional Mapping - Update Spouse Fields'

UPDATE		DO
SET			[SpouseFirstName]	=	D.[FirstName],
			[SpouseGDR]			=	D.[eeGenderID],
			[SpouseDOB]			=	D.[DateOfBirth]	
FROM		DataOutSPLWorldGroupC08Unum DO
				INNER JOIN	Persons50 AS P	
								ON		P.[mapJobsID]	=	DO.[mapJobsID]
								AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN	Dependents50 as D
								ON		D.[mapJobsID]	=	DO.[mapJobsID]
								AND		D.[PersonsID]	=	P.[PersonsID]
								AND		D.[eeDependentRelationID] in (2, 8) 	-- 2 Spouse, 8 Domestic Partner
WHERE		DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Effective Date - Use date provided in JobRegistry Key OE_Flag_DateAsOfDate
*************************************************************************/


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OE_Flag_DateAsOfDate', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'') != '' 
	BEGIN
		
		SET @varLogMsg = 'OE_Flag_DateAsOfDate = ' + @varJobKeyValue
									
		
		UPDATE	DO
		SET		[EffectiveDate] = @varJobKeyValue
		FROM	DataOutSPLWorldGroupC08Unum DO
		WHERE	DO.[mapJobsID]	=	@intJobsID
							

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	END
ELSE
	BEGIN
		
		SET @varLogMsg = 'OE_Flag_DateAsOfDate not set'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	END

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
	Signature Date
		Most recent Assignment date from Products 14,16,18
*************************************************************************/
SET @varLogMsg = 'Create #tmpAssignment'

CREATE TABLE #tmpAssignment
(
	PersonsID int,
	AssignmentDate datetime
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	
SET @varLogMsg = 'Signature Date - Populate #tmpAssignment'

INSERT INTO #tmpAssignment
SELECT 	DO.[PersonsID], Max(PC.[AssignmentDate]) as MaxAssignmentDate
FROM	DataOutSPLWorldGroupC08Unum DO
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
											AND		PROD.[EmployerKey]		in	('14','16','18')
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
											AND		OPT.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
GROUP BY
		DO.[PersonsID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	

SET @varLogMsg = 'Update Signature Date from #tmpAssignment'

UPDATE		DO
SET			[SignatureDate] =	t.AssignmentDate
FROM		DataOutSPLWorldGroupC08Unum DO
				INNER JOIN	#tmpAssignment AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
DROP TABLE #tmpAssignment		



/***********************************************************
	Product Specific fields
	Employee Voluntary Life
	Product 14, Option 1 or 2
***********************************************************/

SET @varLogMsg = 'Populate Product Specific fields Product 14, Option 1 or 2'

UPDATE	DO	
SET		[EELifeBenefitID]				=	'LM',
		[EELifePlanCode]				=	'5.0AN1',
		[EELifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[EELifeBenefitQualifyingDate]	=	PC.[EventDate],
		[EELifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[EELifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[EELifeBenefitSelectionAmount]	=	PC.[Volume],
		[Tobacco]		= 	CASE
								WHEN OPT.[EmployerKey] = '1' THEN 'Y'
								WHEN OPT.[EmployerKey] = '2' THEN 'N'
							END
							
FROM	DataOutSPLWorldGroupC08Unum	DO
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/***********************************************************
	Product Specific fields
	Spouse Voluntary Life
	Product 16, Option 1 
***********************************************************/

SET @varLogMsg = 'Populate Product Specific fields Product 16, Option 1'

UPDATE	DO	
SET		[SpouseLifeBenefitID]				=	'LS',
		[SpouseLifePlanCode]				=	'5.0AN1',
		[SpouseLifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[SpouseLifeBenefitQualifyingDate]	=	PC.[EventDate],
		[SpouseLifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[SpouseLifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[SpouseLifeBenefitSelectionAmount]	=	PC.[Volume],
		[SpouseCoverage]					=	'Y'
FROM	DataOutSPLWorldGroupC08Unum	DO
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/***********************************************************
	Product Specific fields
	Child Voluntary Life
	Product 18, Option 1 
***********************************************************/

SET @varLogMsg = 'Populate Product Specific fields Product 18, Option 1'

UPDATE	DO	
SET		[ChildLifeBenefitID]				=	'LC',
		[ChildLifePlanCode]				=	'5.0AN1',
		[ChildLifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[ChildLifeBenefitQualifyingDate]	=	PC.[EventDate],
		[ChildLifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[ChildLifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[ChildLifeBenefitSelectionAmount]	=	PC.[Volume],
		[ChildCoverage]					=	'Y'
FROM	DataOutSPLWorldGroupC08Unum	DO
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
			AND		PROD.[EmployerKey]	in	('18')
		INNER JOIN camOptions AS OPT
			ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
			AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
			AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'DOH',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'TermDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'DOB',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SpouseDOB',	101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SignatureDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'EffectiveDate',	101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'EELifeBenefitEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'EELifeBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'EELifeBenefitSignatureDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'EELifeBenefitTermDate',	101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SpouseLifeBenefitEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SpouseLifeBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SpouseLifeBenefitSignatureDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SpouseLifeBenefitTermDate',	101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'ChildLifeBenefitEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'ChildLifeBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'ChildLifeBenefitSignatureDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'ChildLifeBenefitTermDate',	101

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'MemberID'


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
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
	
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0

											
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
		SET @varLogMsg = 'Clear Product Specific Fields for Terminated records added back'
		
		UPDATE	DO
		SET		[EELifeBenefitID]					=	NULL,
				[EELifePlanCode]					=	NULL,
				[EELifeBenefitEffectiveDate] 		=	NULL,
				[EELifeBenefitQualifyingDate]		=	NULL,
				[EELifeBenefitSignatureDate]		=	NULL,
				[EELifeBenefitTermDate]				=	NULL,
				[EELifeBenefitSelectionAmount]		=	NULL,
				[SpouseLifeBenefitID]				=	NULL,
				[SpouseLifePlanCode]				=	NULL,
				[SpouseLifeBenefitEffectiveDate] 	=	NULL,
				[SpouseLifeBenefitQualifyingDate]	=	NULL,
				[SpouseLifeBenefitSignatureDate]	=	NULL,
				[SpouseLifeBenefitTermDate]			=	NULL,
				[SpouseLifeBenefitSelectionAmount]	=	NULL,
				[ChildLifeBenefitID]				=	NULL,
				[ChildLifePlanCode]					=	NULL,
				[ChildLifeBenefitEffectiveDate] 	=	NULL,
				[ChildLifeBenefitQualifyingDate]	=	NULL,
				[ChildLifeBenefitSignatureDate]		=	NULL,
				[ChildLifeBenefitTermDate]			=	NULL,
				[ChildLifeBenefitSelectionAmount]	=	NULL
		FROM	DataOutSPLWorldGroupC08Unum	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
				
		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		
		-- Product 14  EE Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag14',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 14,					-- CompareChanges 
													@intFileFormatsID		= 664,					-- mapFileFormatsID 
													@intTablesID			= 651,					-- mapTablesID	
													@intAddBackTerm			= 1
													
		-- Product 16  Spouse Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag16',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 16,					-- CompareChanges 
													@intFileFormatsID		= 664,					-- mapFileFormatsID 
													@intTablesID			= 651,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 18  Child Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag18',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 18,					-- CompareChanges 
													@intFileFormatsID		= 664,					-- mapFileFormatsID 
													@intTablesID			= 651,					-- mapTablesID	
													@intAddBackTerm			= 1
														
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Mark Product Specific Action Flags', 1										
		
		
		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC08Unum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EELifeBenefitTermDate',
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
									@varTableName			= 'DataOutSPLWorldGroupC08Unum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SpouseLifeBenefitTermDate',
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
									@varTableName			= 'DataOutSPLWorldGroupC08Unum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ChildLifeBenefitTermDate',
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
			Update Records added back from Archive to have most recent Demographic Data
		**********************************************************************************************/
		SET @varLogMsg = 'Update Records added back from Archive to have most recent Demographic Data'
		
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary1Value]
		FROM		DataOutSPLWorldGroupC08Unum	DO
					INNER JOIN Persons50 AS P				
						ON	P.[mapJobsID]		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
						ON	PSV.[mapJobsID]		=	P.[mapJobsID]
						AND	PSV.[EmployersID]	=	P.[EmployersID]
						AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
			
		/**********************************************************************************************	
			Spouse Records added back
		**********************************************************************************************/
		SET @varLogMsg = 'Spouse Records added back'
		
		UPDATE		DO
		SET			[SpouseFirstName]	=	D.[FirstName],
					[SpouseGDR]			=	D.[eeGenderID],
					[SpouseDOB]			=	D.[DateOfBirth]	
		FROM		DataOutSPLWorldGroupC08Unum DO
					INNER JOIN	Persons50 AS P	
						ON		P.[mapJobsID]	=	DO.[mapJobsID]
						AND		P.[MapperID]	=	DO.[MapperID]
					INNER JOIN	Dependents50 as D
						ON		D.[mapJobsID]	=	DO.[mapJobsID]
						AND		D.[PersonsID]	=	P.[PersonsID]
						AND		D.[eeDependentRelationID] in (2,8)
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

		/*************************************************************************
			CONVERSION -- For Spouse Gender.
		*************************************************************************/
		SET @varLogMsg = 'CONVERSION -- For Spouse Gender'
		
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
			
		/***********************************************************
			Populate the TermDate if all active coverages are termed
		***********************************************************/
		SET @varLogMsg = 'Populate the TermDate if all active coverages are termed'
		
		DECLARE @varEffectiveDateFieldNames as varchar(2000)
		DECLARE @varCoverageEndDateFieldNames as varchar(2000)
		
		SET		@varEffectiveDateFieldNames 	= 'EELifeBenefitEffectiveDate,SpouseLifeBenefitEffectiveDate,ChildLifeBenefitEffectiveDate'
		SET		@varCoverageEndDateFieldNames 	= 'EELifeBenefitTermDate,SpouseLifeBenefitTermDate,ChildLifeBenefitTermDate'
		
		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutSPLWorldGroupC08Unum',			-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															3,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date
															
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


		/***********************************************************
			Determine the Termination Reason, if any
			- Employee Termination
		***********************************************************/
		SET @varLogMsg = 'Term reason TE'
		
		-- Employee Terminated from Employment (PersonsStatus = 1) 
		UPDATE		DO
		SET			[TermReason]	=	CASE 
											WHEN P.[eePersonStatusID] = 1 THEN 'TE'
											ELSE NULL
										END								
		FROM		DataOutSPLWorldGroupC08Unum DO
						INNER JOIN	Persons50 AS P	
							ON		P.[mapJobsID]			=	DO.[mapJobsID]
							AND		P.[MapperID]			=	DO.[MapperID]
							AND		P.[eePersonStatusID]	= 	1
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

		/***********************************************************
			Determine the Termination Reason, if any
			- Declined Coverage
		***********************************************************/
			
		SET @varLogMsg = 'Term reason DC'

		-- Opt out
		UPDATE		DO
		SET			[TermReason]	=	'DC'
		FROM		DataOutSPLWorldGroupC08Unum DO
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		AND			DO.[TermReason] IS NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Update NewMemberID to MemberID if the SSN has changed.
		**********************************************************************************************/
		UPDATE	DO
		SET		[NewMemberID] = DO.[MemberID]
		FROM	DataOutSPLWorldGroupC08Unum DO
				INNER JOIN	ArchiveDataOutSPLWorldGroupC08Unum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																		AND	ADO.[MapperID]	=	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[MemberID],'') != ISNULL(ADO.[MemberID],'')
		
		
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'DOH',			101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'DOB',			101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'SpouseDOB',	101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'TermDate',		101
	
		EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC08Unum', 'NewMemberID'
		
					
		/**********************************************************************************************	
						Do not send terms DataOut Records more than once
		**********************************************************************************************/
		SET @varLogMsg = 'Sent Term records only once'
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutSPLWorldGroupC08Unum',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
				
		/**********************************************************************************************	
				Send EE Coverage Records regardless of whether or not they change
		**********************************************************************************************/		
		SET @varLogMsg = 'Send EE Coverage Records regardless of whether or not they change'
		
		UPDATE	DO
		SET		DO.[ActionFlag14] = 'C'
		FROM	DataOutSPLWorldGroupC08Unum DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag14] IS NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		

		/**********************************************************************************************	
				Send Record for changes to SP or CH records (update Action Flag)
		**********************************************************************************************/		
		SET @varLogMsg = 'Send Record for changes to SP or CH records (update Action Flag)'
		
		UPDATE	DO
		SET		DO.[ActionFlag] = 'C'
		FROM	DataOutSPLWorldGroupC08Unum DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NULL
		AND		
			(
					DO.[ActionFlag16] IS NOT NULL
				OR
					DO.[ActionFlag18] IS NOT NULL
			)
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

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
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/
/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

SET @varLogMsg = 'Populate eEnroll2 on 1st record only'

UPDATE	DO
SET		[eEnroll2] = NULL
FROM	DataOutSPLWorldGroupC08Unum DO
WHERE	DO.[mapJobsID] = @intJobsID


DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutSPLWorldGroupC08Unum DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutSPLWorldGroupC08Unum DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutSPLWorldGroupC08Unum DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	

		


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
