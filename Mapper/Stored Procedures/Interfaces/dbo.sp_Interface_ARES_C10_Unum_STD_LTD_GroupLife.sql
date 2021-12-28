CREATE PROCEDURE stage.sp_Interface_ARES_C10_Unum_STD_LTD_GroupLife
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a STD, LTD, Group Life pull from Ares Corporation to Unum

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		03/03/2006		Created 	TD #1115 (BAEDI) and ITG #35524

History:	

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 72
SET			@intJobsID 		= 862

exec 		dbo.sp_Interface_ARES_C10_Unum_STD_LTD_GroupLife 	@intEmployersID, @intJobsID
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
	SET 	@intJobsID 			= 862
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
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


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOB',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'TermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOH',	101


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
				SET @intError = 10
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data, salary and division.
		**********************************************************************************************/
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary1Value],
					Division	=	CASE WHEN EL.[EmployerKey] = '6'
										 THEN '0002'
										 ELSE '0001'
									END
		FROM		DataOutARESC10UnumSTDLTDGroupLife	DO
					INNER JOIN Persons50 AS P				
									ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camEmployersLocation AS EL
									ON  EL.[EmployersID] = P.[EmployersID]
									AND EL.[EmployersLocationID] = P.[EmployersLocationID]										
					INNER JOIN PersonSalaryValue50 AS PSV
									ON	PSV.[mapJobsID]		=	P.[mapJobsID]
									AND	PSV.[EmployersID]	=	P.[EmployersID]
									AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'



		
		/***********************************************************
			Determine the Termination Reason, if any
		***********************************************************/
		
		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	CASE 
											WHEN P.[eePersonStatusID] = 1 THEN 'TE'
											WHEN P.[eePersonStatusID] = 2 THEN 'DT'
										END								
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 2)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		
		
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

		
		/***********************************************************
			Termination Date
			Greatest of CoverageEndDates for products 5,6,13
		***********************************************************/	
		CREATE TABLE #tmpTermDate
		(
			PersonsID int,
			TermDate datetime
		)
		
		INSERT INTO #tmpTermDate
		SELECT DO.[PersonsID], Max(PC.[CoverageEndDate]) as MaxTermDate
		FROM	DataOutARESC10UnumSTDLTDGroupLife DO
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
									AND		PROD.[EmployerKey]		in	('5','6','13')
						INNER JOIN camOptions AS OPT
									ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
									AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
									AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
									AND		OPT.[EmployerKey]		=	'1'
		WHERE	DO.[mapJobsID]	=	@intJobsID
		GROUP BY
				DO.[PersonsID]
		
		
		
		UPDATE		DO
		SET			[TermDate] =	t.TermDate
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	#tmpTermDate AS t	
									ON		t.[PersonsID]			=	DO.[PersonsID]
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[TermReason] IS NOT NULL
		AND		DO.[ActionFlag] = 'T'
		
		DROP TABLE #tmpTermDate		

		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOH',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOB',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'TermDate',	101
		
		/**********************************************************************************************	
		--				Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutARESC10UnumSTDLTDGroupLife DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
		
		
		/**********************************************************************************************	
						Sent Terms Once
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutARESC10UnumSTDLTDGroupLife',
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
		SET @intError = 12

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
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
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

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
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
			WHEN 7 THEN 'Error There was a Problem with sp_br_Consolidate_Pending_And_PersonCoverage_Tables.'
			WHEN 8 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 9 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 10 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 11 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 12 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 13 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
