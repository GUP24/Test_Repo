CREATE PROCEDURE stage.sp_JobLogic_ARES_C09_Unum_Voluntary_Life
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
			from Unum Voluntary Life to Merlin for Ares Corporation
Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None
Authors	:	Richard W Collins		03/03/2006
History:	Richard W Collins		03/03/2006	Created		TD #1114 (BAEDI) and ITG #35524
			Richard W Collins		05/17/2006	Modified	TD #1357 (BAEDI) and ITG #37427
			* 	Converted to DP.NET
			* 	Corrected bug in Case #2 and #3 in track changes logic where ARES C10 table name
				was used instead of ARES C09 table name
			*	Added code to mark all EE Coverage Records as changed
			
			Richard W Collins		05/24/2006	Modified	TD #1357 (BAEDI) and ITG #37427
			Added logic for Effective Date field
			
			Richard W Collins		07/24/2006	Modified	TD #922 (BAEDI) 
			Removed call to ZeroPad, fixed potential bug in term add back with eEnroll2 count
				
Notes:		
Sample:
DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int
SET 	@intEmployersID		= 72
SET		@intJobsID 			= 861
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
EXEC 	[dbo].[sp_JobLogic_ARES_C09_Unum_Voluntary_Life]	@intEmployersID, 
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
	SET 	@intEmployersID		= 72
	SET		@intJobsID 			= 861
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/
SET NOCOUNT ON
SET @varStoredProc = 'sp_JobLogic_ARES_C09_Unum_Voluntary_Life'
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
FROM		DataOutARESC09UnumVoluntaryLife DO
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
INSERT INTO #tmpAssignment
SELECT DO.[PersonsID], Max(PC.[AssignmentDate]) as MaxAssignmentDate
FROM	DataOutARESC09UnumVoluntaryLife DO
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
											AND		OPT.[EmployerKey]		=	'1'
WHERE	DO.[mapJobsID]	=	@intJobsID
GROUP BY
		DO.[PersonsID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Signature Date - Populate #tmpAssignment', 1
UPDATE		DO
SET			[SignatureDate] =	t.AssignmentDate
FROM		DataOutARESC09UnumVoluntaryLife DO
				INNER JOIN	#tmpAssignment AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Signature Date - Update', 1
	
DROP TABLE #tmpAssignment		
/*************************************************************************
	TD #1357
	Effective Date
		Most recent CoverageChangeDate date from Products 14,16,18 
*************************************************************************/
CREATE TABLE #tmpEffectiveDate
(
	PersonsID int,
	CoverageChangeDate datetime
)
INSERT INTO #tmpEffectiveDate
SELECT DO.[PersonsID], Max(PC.[CoverageChangeDate]) as MaxEffectiveDate
FROM	DataOutARESC09UnumVoluntaryLife DO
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
											AND		OPT.[EmployerKey]		=	'1'
WHERE	DO.[mapJobsID]	=	@intJobsID
GROUP BY
		DO.[PersonsID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Effective Date - Populate #tmpAssignment', 1
UPDATE		DO
SET			[EffectiveDate] =	t.CoverageChangeDate
FROM		DataOutARESC09UnumVoluntaryLife DO
				INNER JOIN	#tmpEffectiveDate AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Effective Date - Update', 1
	
DROP TABLE #tmpEffectiveDate		
/***********************************************************
	Product Specific fields
	Employee Voluntary Life
	Product 14, Option 1
***********************************************************/
UPDATE	DO	
SET		[EELifeBenefitID]				=	'LM',
		[EELifePlanCode]				=	'5.0N22',
		[EELifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[EELifeBenefitQualifyingDate]	=	PC.[EventDate],
		[EELifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[EELifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[EELifeBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutARESC09UnumVoluntaryLife	DO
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
											AND		OPT.[EmployerKey]	in	('1')
WHERE	DO.[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate Product Specific fields Product 14, Option 1', 1
		
/***********************************************************
	Spouse Voluntary Life
	Product 16, Option 1 
***********************************************************/
UPDATE	DO	
SET		[SpouseLifeBenefitID]				=	'LS',
		[SpouseLifePlanCode]				=	'5.AN27',
		[SpouseLifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[SpouseLifeBenefitQualifyingDate]	=	PC.[EventDate],
		[SpouseLifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[SpouseLifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[SpouseLifeBenefitSelectionAmount]	=	PC.[Volume],
		[SpouseCoverage]					=	'Y'
FROM	DataOutARESC09UnumVoluntaryLife	DO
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
	Child Voluntary Life
	Product 18, Option 1
***********************************************************/
UPDATE	DO	
SET		[ChildLifeBenefitID]				=	'LC',
		[ChildLifePlanCode]					=	'5.AN12',
		[ChildLifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[ChildLifeBenefitQualifyingDate]	=	PC.[EventDate],
		[ChildLifeBenefitSignatureDate]		=	PC.[AssignmentDate],
		[ChildLifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[ChildLifeBenefitSelectionAmount]	=	PC.[Volume],
		[ChildCoverage]						=	'Y'
FROM	DataOutARESC09UnumVoluntaryLife	DO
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
											AND		OPT.[EmployerKey]	= '1'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate Product Specific fields Product 18, Option 1', 1
/*************************************************************************
BUSINESS RULE
*************************************************************************/
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'DOH',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'TermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'DOB',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseDOB',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseCoverage',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'EELifeBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'EELifeBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'EELifeBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'EELifeBenefitTermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseLifeBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseLifeBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseLifeBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseLifeBenefitTermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'ChildLifeBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'ChildLifeBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'ChildLifeBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'ChildLifeBenefitTermDate',	101
-- TD #1357
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'MemberID'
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
		FROM	DataOutARESC09UnumVoluntaryLife	DO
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
													@intFileFormatsID		= 637,					-- mapFileFormatsID 
													@intTablesID			= 626,					-- mapTablesID	
													@intAddBackTerm			= 1
													
		-- Product 16  Spouse Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag16',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 16,					-- CompareChanges 
													@intFileFormatsID		= 637,					-- mapFileFormatsID 
													@intTablesID			= 626,					-- mapTablesID	
													@intAddBackTerm			= 1
		-- Product 18  Child Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag18',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 18,					-- CompareChanges 
													@intFileFormatsID		= 637,					-- mapFileFormatsID 
													@intTablesID			= 626,					-- mapTablesID	
													@intAddBackTerm			= 1
														
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Mark Product Specific Action Flags', 1										
		
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutARESC09UnumVoluntaryLife',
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
									@varTableName			= 'DataOutARESC09UnumVoluntaryLife',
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
									@varTableName			= 'DataOutARESC09UnumVoluntaryLife',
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
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary1Value]
		FROM		DataOutARESC09UnumVoluntaryLife	DO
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
		FROM		DataOutARESC09UnumVoluntaryLife DO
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
		
		SET		@varEffectiveDateFieldNames 	= 'EELifeBenefitEffectiveDate,SpouseLifeBenefitEffectiveDate,ChildLifeBenefitEffectiveDate'
		SET		@varCoverageEndDateFieldNames 	= 'EELifeBenefitTermDate,SpouseLifeBenefitTermDate,ChildLifeBenefitTermDate'
		
		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutARESC09UnumVoluntaryLife',		-- DataOut Table Name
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
		FROM		DataOutARESC09UnumVoluntaryLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 2)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #1', 1																
			
		-- Case #2, Class change from Eligible to Ineligible
		-- Additional Information is Dynamically mapped to eeClassID from Persons50
		
		-- TD #1357 - Corrected DataOut, ArchiveDataOut Table name
		UPDATE		DO
		SET			[TermReason]	=	'CT'
		FROM		DataOutARESC09UnumVoluntaryLife DO
						INNER JOIN	ArchiveDataOutARESC09UnumVoluntaryLife AS ADO
									ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
									AND		ADO.[MapperID]	=	DO.[MapperID]
									AND		ADO.[AdditionalInformation]	IN	(1,4,5,6,7,8,9,10,11,63,64,65) -- Previous Eligible eeClassIDs
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]	=	DO.[mapJobsID]
									AND		P.[MapperID]	=	DO.[MapperID]
									AND		P.[eeClassID]	=	3				-- Ineligible eeClassID
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'	
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #2', 1																
			
		-- Case #3, All Products 14, 16, 18 have Term dates (i.e. the TermDate is present but no other Term Reason
		
		-- TD #1357 - Corrected DataOut Table name and added AND DO.[TermReason] IS NULL
		UPDATE		DO
		SET			[TermReason]	=	'DC'
		FROM		DataOutARESC09UnumVoluntaryLife DO
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			DO.[TermDate] IS NOT NULL
		AND			DO.[TermReason] IS NULL
					EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #3', 1																
		
		
		/**********************************************************************************************	
				TD #1357 
				Update NewMemberID to MemberID if the SSN has changed.
		**********************************************************************************************/
		UPDATE		DO
		SET			[NewMemberID] = ADO.[MemberID]
		FROM		DataOutARESC09UnumVoluntaryLife DO
						INNER JOIN	ArchiveDataOutARESC09UnumVoluntaryLife AS ADO
									ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
									AND		ADO.[MapperID]	=	DO.[MapperID]
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			ISNULL(DO.[MemberID],'') != ISNULL(ADO.[MemberID],'')
		
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'DOH',			101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'DOB',			101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseDOB',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'TermDate',		101
		-- TD #1357
		EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'NewMemberID'
		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format records added back from Archive', 1																
		
		/**********************************************************************************************	
						Do not send terms DataOut Records more than once
		**********************************************************************************************/
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutARESC09UnumVoluntaryLife',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send terms DataOut Records more than once', 1																
					
		/**********************************************************************************************	
				Send EE Coverage Records regardless of whether or not they change
		**********************************************************************************************/		
		
		UPDATE	DO
		SET		DO.[ActionFlag14] = 'C'
		FROM	DataOutARESC09UnumVoluntaryLife DO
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
FROM	DataOutARESC09UnumVoluntaryLife DO
WHERE	DO.[mapJobsID] = @intJobsID
DECLARE @intRecordCount int
DECLARE @intTopRecordID int
SELECT	@intRecordCount = Count(*)
FROM	DataOutARESC09UnumVoluntaryLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutARESC09UnumVoluntaryLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutARESC09UnumVoluntaryLife DO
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
