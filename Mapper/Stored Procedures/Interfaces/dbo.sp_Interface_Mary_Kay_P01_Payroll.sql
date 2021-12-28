CREATE PROCEDURE stage.sp_Interface_Mary_Kay_P01_Payroll
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Mary Kay P01 pull.

Inputs  :   EmployersID, 
			JobID
		
Returns :   None

History:	Nathan Johnson		10/05/2004	Created
			
			Thuy Bui			02/22/2005	Do not send term more than once
			
			Thuy Bui			05/16/2005	Do not send term more than once
											Take out "AND	ADO.[ErrorFlag] IS NULL"
										
			Richard W Colins	10/27/2005	Per TD #346 - ClassID is not being used to determine eligibility any longer. 
											Now PersonsStatus is used to determine eligibility.  Removed code restricting data based
											on ClassID = 99
											
			Richard W Colins	 1/11/2005	Per TD #877 - Modified to Death event.
														- Modified to set "fabricated" Award AD&D products Coverage end date 
														  to Award Life Coverage End date
		
	
										
			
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
	SET 	@intEmployersID 	= 65
	SET 	@intJobsID 			= 545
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
exec sp_DATAOUT_Mary_Kay_P01_Payroll	@intEmployersID, 
					@intJobsID,
					@intLogLoadID

/*
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intLogLoadID, 
				1
*/
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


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
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/



-- UPDATE THE TERMINATION RECORDS 
IF @intTrackChanges = 1 
	BEGIN
		--Flag the New Records with a N
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
							@intJobsID, 
							@vcAdditionalClause	= ' and A.ProductBAFFCode = B.ProductBAFFCode ',
							@intAddBackTerm		= 1,
							@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		--		Set Coverage End Date for termed records
		DECLARE	@varValue	varchar(255)
		SET	@varValue = CONVERT(VARCHAR, GETDATE(), 101)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '13',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '7',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '14',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '8',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '16',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '10',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '18',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= 'DataOutMaryKayP01Payroll',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'CoverageEndDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= '12',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		--exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutxxx', 'xxxxDate',	101




		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END
	END
	
/*************************************************************************
	Show all records where the persons status != 1 that were previously marked as
	'99' for not showing new terms.
*************************************************************************/

UPDATE	DO
SET		DO.[ErrorFlag] = NULL
FROM	DataOutMaryKayP01Payroll 	DO
		INNER JOIN	Persons50		P	ON	DO.[mapJobsID] = P.[mapJobsID]
										AND	DO.[PersonsID] = P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] != 1
AND		DO.[ErrorFlag] in ('99','98')


/*************************************************************************
	Send Terms Once
*************************************************************************/

UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutMaryKayP01Payroll AS DO
		INNER JOIN ArchiveDataOutMaryKayP01PayrollHistory AS ADO	ON 	ADO.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADO.[MapperID] 						= 	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
																	AND	ISNULL(ADO.[CoverageEndDate], '') 	= 	ISNULL(DO.[CoverageEndDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageEndDate] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
AND 	ADO.[ActionFlag] = 'T'

	
/*************************************************************************
	Correct the status indicator for all records added back as termed since
	the employee was termed.
	
	Updated per TD #877
*************************************************************************/
UPDATE 	DO
SET		StatusIndicator  = CASE WHEN P.[eePersonStatusID] = 1 THEN 2
 								WHEN P.[eePersonStatusID] = 2 THEN 3
 							END
FROM 	DataOutMaryKayP01Payroll DO
		INNER JOIN Persons50 P 	ON 	DO.[mapJobsID] = P.[mapJobsID]
								AND	DO.[PersonsID] = P.[PersonsID]
WHERE 	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ActionFlag] = 	'T'


/*************************************************************************
	TD #877
	Use Award Life CoverageEndDate on Award AD&D fabricated termination
*************************************************************************/

UPDATE 	DO
SET		[CoverageEndDate] = DO2.[CoverageEndDate]
FROM 	DataOutMaryKayP01Payroll DO
		INNER JOIN DataOutMaryKayP01Payroll DO2		ON	DO.[mapJobsID] 			=	DO2.[mapJobsID]
													AND	DO.[PersonsID]			=	DO2.[PersonsID]
													AND	DO.[ActionFlag]			=	'T'
													AND	DO.[ProcessOrder]		=	2		-- Fabricated Award AD&D record
													AND	DO2.[ProductBAFFCode]	=	'13'
													AND DO2.[CoverageEndDate] 	IS NOT NULL
WHERE 	DO.[mapJobsID] 		= 	@intJobsID

/*************************************************************************
	TD #877
	Check to see if 2 records for Award AD&D are on the file and if so the
	error out the fabricated one.
*************************************************************************/
UPDATE	DO
SET	ErrorFlag = '3'
FROM	DataOutMaryKayP01Payroll DO
	INNER JOIN	DataOutMaryKayP01Payroll DO2
		ON	DO.[mapJobsID]		=	DO2.[mapJobsID]
		AND	DO.[PersonsID]		=	DO2.[PersonsID]
		AND	DO.[ProductID]		=	DO2.[ProductID]
		AND	DO.[ProcessOrder] 	=	2
		AND	DO2.[ProcessOrder]	=	1
WHERE	DO.[mapJobsID] = @intJobsID

/*************************************************************************
	TD #877
	Set Termed records CoverageIndicator = 1
*************************************************************************/
UPDATE	DO
SET		CoverageIndicator = '0'
FROM	DataOutMaryKayP01Payroll DO
WHERE	DO.[mapJobsID]	= @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
				DO.[ActionFlag] = 'T'
			OR
				DO.[CoverageEndDate] IS NOT NULL
		)




-- Set the ClassID to the current ClassID, if it got added back from the Archive, 
-- and it no longer matches.
-- Removed per TD #346
/*
update 	DO
set		ClassID = C.EmployerKey
from 	DataOutMaryKayP01Payroll DO
		left outer join 	Persons50 P
			on DO.mapJobsID = P.mapJobsID
			and DO.PersonsID = P.PersonsID
		join	camClasses C			
			on	C.EmployersID 	= 	P.EmployersID
			and	C.eeClassID 	= 	P.eeClassID
where 	DO.mapJobsID = @intJobsID
and		DO.ClassID != C.EmployerKey
*/

-- Do not send term more than once
/*
UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutMaryKayP01Payroll AS DO
		INNER JOIN ArchiveDataOutMaryKayP01PayrollHistory AS ADO	ON 	ADO.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADO.[MapperID] 						= 	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
																	AND	ISNULL(ADO.[CoverageEndDate], '') 	= 	ISNULL(DO.[CoverageEndDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageEndDate] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
*/

-- Only send Consultants that have moved to ClassID 99 ONCE
-- Removed per TD #346
/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutMaryKayP01Payroll AS DO
		INNER JOIN ArchiveDataOutMaryKayP01Payroll AS ADO	ON 	ADO.[mapJobsID]			=	DO.[mapJobsID]
															AND ADO.[MapperID] 			= 	DO.[MapperID]
															AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
															AND	ADO.[ClassID] 			= 	DO.[ClassID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS 	NULL
AND		DO.[ClassID] 	= 	'99'
*/

-- Log the Changes if we are not running in Test Mode
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory		= 1,
							@intLogErrorsToArchive 	= 1
							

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
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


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
