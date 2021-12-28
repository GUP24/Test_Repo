   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PERA_C06_Unum_ESO]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PERA_C06_Unum_ESO]
GO



CREATE PROCEDURE [dbo].[sp_Interface_PERA_C06_Unum_ESO]
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do an ESO New Approval Mailer for CoPERA

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Jason Carden			05/20/2005

History:	Jason Carden			05/20/2005	Created

Notes:		Richard W Collins		05/23/2005	Modified
			Continued work on developing this interface.

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 68
SET			@intJobsID 		= 689

exec 		dbo.sp_Interface_PERA_C06_Unum_ESO 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 68
	SET 	@intJobsID 			= 694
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
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	UPDATE EEVoluntaryLifeCurrentVolume 
**************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeCurrentVolume] 	= PC.[Volume],
		DO.[OptionBAFFCode]					= OPT.[EmployerKey]
FROM	DataOutPERAC06UnumESO DO
JOIN 	PersonCoverage50 	AS PC
		ON  PC.[mapJobsID] 	= 	DO.[mapJobsID]
		AND PC.[PersonsID] 	= 	DO.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND PROD.[ProductsID] 	=	PC.[ProductsID]
		AND PROD.[EmployerKey]	=	'14'
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
		AND OPT.[ProductsID] 	=	PC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		AND OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND 	DO.[ErrorFlag] IS NULL


/*************************************************************************
	Option BAFF Code 
**************************************************************************/
UPDATE	DO
SET		DO.[OptionBAFFCode]					= OPT.[EmployerKey]
FROM	DataOutPERAC06UnumESO DO
JOIN 	PendingPersCoverage50 	AS PPC
		ON  PPC.[mapJobsID] 	= 	DO.[mapJobsID]
		AND PPC.[PersonsID] 	= 	DO.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PPC.[EmployersID]
		AND PROD.[ProductsID] 	=	PPC.[ProductsID]
		AND PROD.[EmployerKey]	=	'14'
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PPC.[EmployersID]
		AND OPT.[ProductsID] 	=	PPC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PPC.[OptionsID]
		AND OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND 	DO.[ErrorFlag] IS NULL


/*************************************************************************
Populate with Pending Life Volume
**************************************************************************/

-- Get the anniversary date.
DECLARE	@dteAnniversary as datetime

IF(Month(getdate()) >=4)
	SET	@dteAnniversary = Cast('04/01/' + LTRIM(RTRIM(Cast(Year(GetDate()) as varchar))) as datetime)
ELSE
	SET	@dteAnniversary = Cast('04/01/' + LTRIM(RTRIM(Cast(Year(GetDate())-1 as varchar))) as datetime)

-- Create a table to hold life Volumes

DECLARE	@tblLifeVol table(
			minAge int,
			maxAge int,
			OptionID varchar(2),
			Vol int)
			
-- Populate Life Volume Table			
INSERT Into @tblLifeVol (minAge, maxAge, OptionID, Vol)
SELECT	0,24,'1',60500 union all
SELECT	0,24,'2',121000 union all
SELECT	0,24,'3',181500 union all
SELECT	0,24,'4',242000 union all
SELECT  25,29,'1',52250 union all
SELECT  25,29,'2',104500 union all
SELECT  25,29,'3',156750 union all
SELECT  25,29,'4',209000 union all
SELECT	30,34,'1',38500 union all
SELECT	30,34,'2',77000 union all
SELECT	30,34,'3',115500 union all
SELECT	30,34,'4',154000 union all
SELECT	35,39,'1',30800 union all
SELECT	35,39,'2',61600 union all
SELECT	35,39,'3',92400 union all
SELECT	35,39,'4',123200 union all
SELECT	40,44,'1',21500 union all
SELECT	40,44,'2',43000 union all
SELECT	40,44,'3',64500 union all
SELECT	40,44,'4',86000 union all
SELECT	45,49,'1',17000 union all
SELECT	45,49,'2',34000 union all
SELECT	45,49,'3',51000 union all
SELECT	45,49,'4',68000 union all
SELECT	50,54,'1',12000 union all
SELECT	50,54,'2',24000 union all
SELECT	50,54,'3',36000 union all
SELECT	50,54,'4',48000 union all
SELECT	55,59,'1',7500 union all
SELECT	55,59,'2',15000 union all
SELECT	55,59,'3',22500 union all
SELECT	55,59,'4',30000 union all
SELECT	60,64,'1',5000 union all
SELECT	60,64,'2',10000 union all
SELECT	60,64,'3',15000 union all
SELECT	60,64,'4',20000 union all
SELECT	65,69,'1',5000 union all
SELECT	65,69,'2',10000 union all
SELECT	65,69,'3',15000 union all
SELECT	65,69,'4',20000 union all
SELECT	70,300,'1',2500 union all
SELECT	70,300,'2',5000 union all
SELECT	70,300,'3',7500 union all
SELECT	70,300,'4',10000 


-- Update the DataOutPERAC06UnumESO table field EEVoluntaryLifeRequestedVolume
UPDATE	DO
SET		DO.[EEVoluntaryLifeCurrentVolume] 															= 	t.[Vol]
FROM	DataOutPERAC06UnumESO			DO
JOIN	PersonCoverage50 PC 	ON	DO.[mapJobsID] 													= 	PC.[mapJobsID]
									AND	DO.[PersonsID] 												= 	PC.[PersonsID]
JOIN	@tblLifeVol t 				ON 	Cast(DO.[EEVoluntaryLifeCurrentVolume] as decimal(18,2))	= 	Cast(t.[OptionID] as decimal(18,2))
WHERE	DO.[mapJobsID] = @intJobsID
AND
(
		(			t.[MinAge] <= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		t.[MaxAge] >= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		Month(Cast(DO.[EEBirthDate] as datetime)) > Month(@dteAnniversary)
		)
	OR
		(			t.[MinAge] <= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		t.[MaxAge] >= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		Month(Cast(DO.[EEBirthDate] as datetime)) = Month(@dteAnniversary)
			AND		Day(Cast(DO.[EEBirthDate] as datetime)) > Day(@dteAnniversary)
		)
	OR
		(			t.[MinAge] <= DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)
			AND		t.[MaxAge] >= DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)
			AND		Month(Cast(DO.[EEBirthDate] as datetime)) < Month(@dteAnniversary)
		)
)

-- Update the DataOutPERAC06UnumESO table field EEVoluntaryLifeRequestedVolume
UPDATE	DO
SET		DO.[EEVoluntaryLifeRequestedVolume] = t.[Vol]
FROM	DataOutPERAC06UnumESO			DO
JOIN	PendingPersCoverage50 PPC 	ON	DO.[mapJobsID] 		= PPC.[mapJobsID]
									AND	DO.[PersonsID] 		= PPC.[PersonsID]
JOIN	@tblLifeVol t 				ON 	DO.[OptionBAFFCode]	= t.[OptionID]
WHERE	DO.[mapJobsID] = @intJobsID
AND
(
		(			t.[MinAge] <= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		t.[MaxAge] >= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		Month(Cast(DO.[EEBirthDate] as datetime)) > Month(@dteAnniversary)
		)
	OR
		(			t.[MinAge] <= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		t.[MaxAge] >= (DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)-1)
			AND		Month(Cast(DO.[EEBirthDate] as datetime)) = Month(@dteAnniversary)
			AND		Day(Cast(DO.[EEBirthDate] as datetime)) > Day(@dteAnniversary)
		)
	OR
		(			t.[MinAge] <= DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)
			AND		t.[MaxAge] >= DateDiff(yy,Cast(DO.[EEBirthDate] as datetime),@dteAnniversary)
			AND		Month(Cast(DO.[EEBirthDate] as datetime)) < Month(@dteAnniversary)			
		)
)


/*************************************************************************
	Update EE Voluntary Life Amt to be underwritten
**************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeAmttobeUnderwritten] = Cast(ISNULL(DO.[EEVoluntaryLifeRequestedVolume],0) as decimal(18,2)) - Cast(ISNULL(DO.[EEVoluntaryLifeCurrentVolume],0) as decimal(18,2))
FROM	DataOutPERAC06UnumESO			DO
WHERE	DO.[mapJobsID]	=	@intJobsID
	

/*************************************************************************
	Set any NULL EEVoluntaryLifeCurrentVolume to zero
**************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeCurrentVolume] = ISNULL(DO.[EEVoluntaryLifeCurrentVolume],'0')
FROM	DataOutPERAC06UnumESO			DO
WHERE	DO.[mapJobsID]	=	@intJobsID


/*************************************************************************
Error out terminated records
**************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] 	= '1'
FROM	DataOutPERAC06UnumESO DO
JOIN 	PendingPersCoverage50 	AS PPC
		ON  PPC.[mapJobsID] 	= 	DO.[mapJobsID]
		AND PPC.[PersonsID] 	= 	DO.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PPC.[EmployersID]
		AND PROD.[ProductsID] 	=	PPC.[ProductsID]
		AND PROD.[EmployerKey]	=	'14'
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PPC.[EmployersID]
		AND OPT.[ProductsID] 	=	PPC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PPC.[OptionsID]
		AND OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND 	DO.[ErrorFlag] IS NULL
AND		ISNULL(PPC.[CoverageEndDate],'') != ''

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

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC06UnumESO', 'EEBirthDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC06UnumESO', 'EEHireDate',	101

exec sp_br_RoundToWholeNumber	 	@intEmployersID, @intJobsID, 'DataOutPERAC06UnumESO', 'EEVoluntaryLifeAmttobeUnderwritten'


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


