   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PLANE_Summa_Health_Systems_C02_Delta_Dental]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PLANE_Summa_Health_Systems_C02_Delta_Dental]
GO



CREATE PROCEDURE [dbo].[sp_Interface_PLANE_Summa_Health_Systems_C02_Delta_Dental]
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

Authors	:	Richard W Collins		02/09/2006	Created

History:	
			

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 10002
SET		@intJobsID 		= 849

exec 	dbo.sp_Interface_PLANE_Summa_Health_Systems_C02_Delta_Dental 	@intEmployersID, 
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
	SET 	@intEmployersID 	= 10002
	SET 	@intJobsID 			= 849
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
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_dt_BAFFIN_DATAOUTSINGLE		@intEmployersID, 
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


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

/*************************************************************************
	Set Effective Date
*************************************************************************/

UPDATE	DO
SET		EffectiveDate = CASE WHEN BAFFEC.[CoverageChangeDate] < Cast('04-01-2006' as datetime) THEN '04012005'
						ELSE  BAFFEC.[CoverageChangeDate]
						END
FROM	DataOutPlaneSummaHealthC02DeltaDentalDetail DO
		INNER JOIN	DataOutSingleBAFFEmployees BAFFEM 
			ON	BAFFEM.[mapJobsID]	=	DO.[mapJobsID]
			AND	BAFFEM.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
			ON 	BAFFEM.[mapJobsID] 	= BAFFEC.[mapJobsID]
			AND BAFFEM.[MapperID] 	= BAFFEC.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID

/*************************************************************************
	Zip Code Extension
*************************************************************************/

UPDATE	DO
SET		ZipExtension = Right(BAFFEM.[ZipCode],4)
FROM	DataOutPlaneSummaHealthC02DeltaDentalDetail DO
		INNER JOIN	DataOutSingleBAFFEmployees BAFFEM 
			ON	BAFFEM.[mapJobsID]	=	DO.[mapJobsID]
			AND	BAFFEM.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		Len(BAFFEM.[ZipCode]) = 10

/*************************************************************************
	Update DependentRelationID
*************************************************************************/
UPDATE		DO
SET			[RelationshipCode] = '03'
FROM		DataOutPlaneSummaHealthC02DeltaDentalDetail	DO
WHERE		DO.[mapJobsID] = @intJobsID
AND			DO.[RelationshipCode] Not in ('2','02')
AND			DO.[IsSubscriber] = 0

/*************************************************************************
BUSINESS RULE
*************************************************************************/

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'EffectiveDate',	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'TerminationDate',	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'HireDate',	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'DateofBirth',	999

EXEC sp_br_SSN_To_AllNumeric 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'SubscriberSSN'
EXEC sp_br_SSN_To_AllNumeric 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'IndividualSSN'
EXEC sp_br_SSN_To_AllNumeric 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalDetail', 'ChangeSSN'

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
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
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
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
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
-- Header
INSERT INTO DataOutPlaneSummaHealthC02DeltaDentalHeader(mapEmployersID, mapJobsID, mapFileLoadLogID, GroupName, ControlDate, CreationDate)

SELECT	top 1 mapEmployersID, mapJobsID, mapFileLoadLogID, 'Summa', '04012006', Cast(getdate() as varchar)
FROM	DataOutPlaneSummaHealthC02DeltaDentalDetail
WHERE	[mapJobsID] 	= 	@intJobsID


-- Trailer
INSERT INTO DataOutPlaneSummaHealthC02DeltaDentalTrailer(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordCount)

SELECT	mapEmployersID, mapJobsID, mapFileLoadLogID, Count(*) as RecordCount
FROM	DataOutPlaneSummaHealthC02DeltaDentalDetail
WHERE	[mapJobsID] 	= 	@intJobsID
GROUP BY
	mapEmployersID, mapJobsID, mapFileLoadLogID

/*************************************************************************
BUSINESS RULES
*************************************************************************/

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlaneSummaHealthC02DeltaDentalHeader', 'CreationDate',	999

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

