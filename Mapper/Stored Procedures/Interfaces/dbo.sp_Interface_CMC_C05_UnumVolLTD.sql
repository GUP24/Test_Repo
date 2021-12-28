   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_CMC_C05_UnumVolLTD]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_CMC_C05_UnumVolLTD]
GO



CREATE PROCEDURE [dbo].[sp_Interface_CMC_C05_UnumVolLTD]
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Unum Voluntary LTD pull from CMC to Unum

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		02/28/2006

History:	Richard W Collins		02/28/2006		Created		TD #1068 (BAEDI)

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 85
SET			@intJobsID 		= 856

exec 		sp_Interface_CMC_C05_UnumVolLTD 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 85
	SET 	@intJobsID 			= 856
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






/***********************************************************
	Add Type - Fill in with 'O' if this is a rehire
	Rehire is defined as having a termination record previous 
	file which has a termination date of less than 30 days from 
	the current date.
***********************************************************/
UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC05UnumVolLTD DO
				INNER JOIN	ArchiveDataOutCMCC05UnumVolLTD AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) >= DateAdd(d,-30,getdate())		


/*************************************************************************
BUSINESS RULE
*************************************************************************/


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOH',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOB',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'TermDate',	101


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
		
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		UPDATE		DO
		SET			Class 		=	P.[eeClassID],
					FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary2Value]
		FROM		DataOutCMCC05UnumVolLTD	DO
					INNER JOIN Persons50 AS P				
															ON	P.[mapJobsID]		=	DO.[mapJobsID]
															AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
															ON	PSV.[mapJobsID]		=	P.[mapJobsID]
															AND	PSV.[EmployersID]	=	P.[EmployersID]
															AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		/***********************************************************
			Determine the Termination Reason and Termination Date if any.
		***********************************************************/
		
		/***********************************************************
			Case #1, Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
			Use Employee Termination date as the TermDate
		***********************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'TE',
					[TermDate]		=	P.[TerminationDate]
		FROM		DataOutCMCC05UnumVolLTD DO
						INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			P.[eePersonStatusID]	in (1,13,16)
		AND			DO.[ActionFlag] = 'T'
		
		
		/***********************************************************
			Case #2, Employee not Terminated from Employment (PersonsStatus not in 1, 13 or 16) but there is a coverage end date present
			Use Coverage End Date as the TermDate
		***********************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'DC',
					[TermDate]		=	PC.[CoverageEndDate]
		FROM		DataOutCMCC05UnumVolLTD DO
						INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
						INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
						INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'68'
						INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	0		-- Non Opt-Out
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			P.[eePersonStatusID] not in (1,13,16) 		-- Person Status not terminated
		AND			PC.[CoverageEndDate] IS NOT NULL			-- Coverage End date is present
		AND			P.[eeClassID]	=	P.[PreviouseeClassID]	-- No Class Change
		AND			DO.[ActionFlag] = 'T'
		
		
		/***********************************************************
			 Case #3, Class change from Eligible to Ineligible
		***********************************************************/
	
		UPDATE		DO
		SET			[TermReason]	=	'CT',
					[TermDate]		=	PC.[CoverageEndDate] ---?????
		FROM		DataOutCMCC05UnumVolLTD DO
					INNER JOIN	ArchiveDataOutCMCC05UnumVolLTD AS ADO	
												ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
												AND		ADO.[MapperID]	=	DO.[MapperID]
												AND		ADO.[AdditionalInformation]	in ('1','4','8','29') 	--Eligible Classes 
					INNER JOIN Persons50 AS P				
												ON		P.[mapJobsID]	=	DO.[mapJobsID]
												AND		P.[PersonsID]	=	DO.[PersonsID]							
												AND		P.[eeClassID] in (30,31)							-- Ineligible Class
					INNER JOIN PersonCoverage50 AS PC
												ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
												AND		PC.[EmployersID] 	=	P.[EmployersID]
												AND 	PC.[PersonsID] 		= 	P.[PersonsID]		
					INNER JOIN camProducts AS PROD
												ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND		PROD.[EmployerKey]	=	'68'
					INNER JOIN camOptions AS OPT
												ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
												AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
												AND		OPT.[OptOutFlag]	=	0		-- Non Opt-Out												
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		

		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOH',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOB',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'TermDate',	101
		
		/**********************************************************************************************	
		--				Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutCMCC05UnumVolLTD DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutCMCC05UnumVolLTD',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 0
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
	Populate eEnroll2 on 1st record only
*************************************************************************/

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutCMCC05UnumVolLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutCMCC05UnumVolLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutCMCC05UnumVolLTD DO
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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

