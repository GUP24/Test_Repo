CREATE PROCEDURE stage.sp_Interface_ARES_C09_Unum_Voluntary_Life
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Unum Voluntary Life pull for Ares Corporation

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		03/03/2006

History:	Richard W Collins		03/03/2006	Created		TD #1114 (BAEDI) and ITG #35524

				

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 72
SET			@intJobsID 		= 861

exec 		dbo.sp_Interface_ARES_C09_Unum_Voluntary_Life 	@intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 72
	SET 	@intJobsID 			= 861
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
Consolidate Pending Coverages for EOI
*************************************************************************/

EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/

--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

	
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


	

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

	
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



UPDATE		DO
SET			[SignatureDate] =	t.AssignmentDate
FROM		DataOutARESC09UnumVoluntaryLife DO
				INNER JOIN	#tmpAssignment AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID

DROP TABLE #tmpAssignment		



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

	
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/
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




/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END
			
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
		
		/*************************************************************************
			CONVERSION -- For Spouse Gender.
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID

		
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
		
		-- Case #2, Class change from Eligible to Ineligible
		-- Additional Information is Dynamically mapped to eeClassID from Persons50
		UPDATE		DO
		SET			[TermReason]	=	'CT'
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	ArchiveDataOutARESC10UnumSTDLTDGroupLife AS ADO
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
		
		-- Case #3, All Products 14, 16, 18 have Term dates (i.e. the TermDate is present but no other Term Reason
		UPDATE		DO
		SET			[TermReason]	=	'DC'
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
		WHERE		DO.[mapJobsID] = @intJobsID
		AND			DO.[TermDate] IS NOT NULL
		
		
		
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'DOH',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'DOB',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'SpouseDOB',101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC09UnumVoluntaryLife', 'TermDate',	101
		
		
		/**********************************************************************************************	
		--				Do not send terms DataOut Records more than once
		**********************************************************************************************/
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutARESC09UnumVoluntaryLife',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
									

			
	END
	


	
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
	
/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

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
		

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 101)
WHERE 	mapJobsID = @intJobsID

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName',	997


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
