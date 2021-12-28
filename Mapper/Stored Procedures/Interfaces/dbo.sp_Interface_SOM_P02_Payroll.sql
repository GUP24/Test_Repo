CREATE PROCEDURE stage.sp_Interface_SOM_P02_Payroll
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		02/14/2006

History:	Thuy Bui		02/14/2006	Created

			Thuy Bui		03/03/2006	TD #632, set the NewModePremium to implied decimal 
			
			Thuy Bui		04/03/2006	TD #1198
										Sharon Sneed <ssneed>, 4/3/2006: 
										I found 2 issues with the file. Effective dates for terminations can not be 
										less than the product start date and if the coverage is terminated prior to 
										the record making it to the Person's coverage table and there are no 
										coverage records in the persons coverage table, the effective date should be 
										set to the effective date in the archive. ISD updated to version 2006.07
										
			Thuy Bui		04/18/2006	TD #1243, Use PC.ProductStartDate not PROD.ProductPlanStartDate

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 86
SET		@intJobsID 		= 842

exec 	dbo.sp_Interface_SOM_P02_Payroll 	@intEmployersID, 
											@intJobsID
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
	SET 	@intEmployersID 	= 86
	SET 	@intJobsID 			= 842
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
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		CoverageEndDate
*************************************************************************/
UPDATE	DO
SET		[CoverageEndDate] 	= 	PC.[CoverageEndDate],
		[EffectiveDate] 	= 	PC.[CoverageEndDate],
		[NewModePremium] 	= 	'0',
		[BenefitAmount] 	= 	'0'
FROM	DataOutSOMP02Payroll AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
											AND	PC.[ProductsID]		=	DO.[CampusProductsID]
											AND	PC.[CoverageEndDate] IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID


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
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'PolicyNumber'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EmployeeNumber'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EffectiveDate',	110


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID		=	@intEmployersID,  
								@intJobsId 			=	@intJobsID,  
								@varTableName		=	'DataOutSOMP02Payroll',  
								@varFieldName		=	'NewModePremium',  
								@varFindStr			=	'.',  
								@varReplaceStr		=	'',
								@intPrintSQLOnly	=	0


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
											@vcAdditionalClause	= 
												'
												AND A.[ProductBAFFCode]	=	B.[ProductBAFFCode]
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
				For this interface, EffectiveDate field stores either CoverageBeginDate or CoverageEndDate
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSOMP02Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSOMP02Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSOMP02Payroll',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
	END
	

/**********************************************************************************************	
		For termed record, stamp CoverageEndDate w/ archived EffectiveDate if there is not a
		corresponding record in the coverage table
**********************************************************************************************/
UPDATE	DO
SET		[CoverageEndDate] 	= 	ADO.[EffectiveDate]
FROM	DataOutSOMP02Payroll AS DO
		INNER JOIN ArchiveDataOutSOMP02Payroll AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
														AND	ADO.[MapperID]		=	DO.[MapperID]
		LEFT JOIN PersonCoverage50 AS PC 				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
														AND	PC.[PersonsID]		=	DO.[PersonsID]
														AND	PC.[ProductsID]		=	DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		PC.[PersonsID] IS NULL


/**********************************************************************************************	
		For termed record, stamp AdditionalInformation w/ PC.ProductStartDate
**********************************************************************************************/
UPDATE	DO
SET		[AdditionalInformation] 	= 	PC.[ProductStartDate]
FROM	DataOutSOMP02Payroll AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]	=	DO.[mapJobsID]
											AND	PC.[PersonsID]	=	DO.[PersonsID]
											AND	PC.[ProductsID]	=	DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/**********************************************************************************************	
		For termed record, stamp EffectiveDate w/ CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		[EffectiveDate] 	= 	[dbo].[mapMaxDate](
													CAST(DO.[CoverageEndDate] AS datetime),
													CAST(DO.[AdditionalInformation] AS datetime)
													)
FROM	DataOutSOMP02Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		DO.[CoverageEndDate] IS NOT NULL


UPDATE	DO
SET		[NewModePremium] 	= 	'0',
		[BenefitAmount] 	= 	'0'
FROM	DataOutSOMP02Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		DO.[CoverageEndDate] IS	NOT NULL
		
		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMP02Payroll', 'EffectiveDate',	110


/**********************************************************************************************	
		Do not send term
**********************************************************************************************/
EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutSOMP02Payroll',
							@vcColumnName	= 'CoverageEndDate',
							@intTimeOrDays	= 1


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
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
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
EXEC sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


EXEC [dbo].[sp_br_Surround_Fields_With_Double_Quotes]
							@intJobsID 				=	@intJobsID,
							@intNULLDoubleQuotes 	= 	1,
							@intPrintSQLOnly 		= 	0


/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = REPLACE(CONVERT(varchar, GetDate(), 110), '-', '')
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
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
