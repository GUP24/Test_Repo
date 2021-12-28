CREATE PROCEDURE stage.sp_JobLogic_Mary_Kay_C04_ESO
								(  
									@intEmployersID  	as int,   
									@intJobsID    		as int,  
									@intLogLoadID  		as int,  
									@intTestMode  		as int,  
									@intAuditMode  		as int,  
									@intTrackChanges	as int  
								)  

AS


/******************************************************************
Purpose :	This Proc will do a MKI Award Life pull for ESO

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	01/06/2004

History:	Richard W Collins	01/06/2004	Created

			Richard W Collins	01/20/2006	Modified per TD #951
			Removed 2005 logic and updated 2006 logic for new hires file
			
			Richard W Collins	01/24/2006	Modified per TD #951
			Added event indicator logic.
			
			Richard W Collins	01/25/2006	Modified per TD #951
			Added mapping for EECountry.
			
			
			

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID		int

SET 		@intEmployersID		= 65
SET		@intJobsID 		= 628

exec 		dbo.sp_JobLogic_Mary_Kay_C04_ESO 	@intEmployersID, 
							@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

/*
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
*/

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET 	@intEmployersID 	= 65
	SET 	@intJobsID 		= 628
*/


SET NOCOUNT ON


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
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	Add Perons EmployerKey to MiscField3 for all records going into the 
	New Hires Table Only
	Updated per TD #951
*************************************************************************/
SET @varLogMsg = 'Additional Mapping - MiscField3'

--Previous FC step 2
UPDATE		DataOutMaryKayC04UnumESO
SET			[MiscField3] = P.[EmployerKey]
FROM		DataOutMaryKayC04UnumESO DO
			INNER JOIN	Persons50 P 				
													ON 		DO.[mapJobsID]			=		P.[mapJobsID]
													AND		DO.[PersonsID] 			= 		P.[PersonsID]
			INNER JOIN 	PersonCoverage50 	AS PC	
													ON 		PC.[mapJobsID] 			=		P.[mapJobsID]
													AND		PC.[PersonsID] 			=		P.[PersonsID]

			INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 		=		PC.[EmployersID]
													AND 	PROD.[ProductsID] 		= 		PC.[ProductsID]
			INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 		= 		PC.[EmployersID]
													AND 	OPT.[ProductsID] 		= 		PC.[ProductsID]
													AND 	OPT.[OptionsID] 		= 		PC.[OptionsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ISNULL(DO.[PreviousEEClassID],'') in ('64','65','')
AND			ISNULL(DO.[CurrentEEClassID],'') Not In ('64','65', '63', '71')
AND			PROD.[EmployerKey] = '13'
AND 		OPT.[EmployerKey] IN ('1','2','3','4','5')
AND 		YEAR(PC.[CarrierStartDate])	=	2006

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Additional Mapping - Volume'
-- Update Volume
UPDATE		DataOutMaryKayC04UnumESO
SET			[EEBasicLifeVolume] = FLOOR(ROUND(PC.[Volume], 2))
FROM		DataOutMaryKayC04UnumESO DO
			INNER JOIN	Persons50 P 				
													ON 		DO.[mapJobsID]			=		P.[mapJobsID]
													AND		DO.[PersonsID] 			= 		P.[PersonsID]
			INNER JOIN 	PersonCoverage50 	AS PC	
													ON 		PC.[mapJobsID] 			=		P.[mapJobsID]
													AND		PC.[PersonsID] 			=		P.[PersonsID]

			INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 		=		PC.[EmployersID]
													AND 	PROD.[ProductsID] 		= 		PC.[ProductsID]
			INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 		= 		PC.[EmployersID]
													AND 	OPT.[ProductsID] 		= 		PC.[ProductsID]
													AND 	OPT.[OptionsID] 		= 		PC.[OptionsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			PROD.[EmployerKey] = '13'
AND 		OPT.[EmployerKey] IN ('1','2','3','4','5')


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	
-- Update Event Indicator
-- Product 13, Opt 1-5
SET @varLogMsg = 'Additional Mapping - Event Indicator'

UPDATE		DataOutMaryKayC04UnumESO
SET			[EventIndicator] = 	CASE WHEN DO.[EventIndicator] = 'E' THEN 'M1'
									WHEN DO.[EventIndicator] = 'S' THEN 'M2'
								END
FROM		DataOutMaryKayC04UnumESO DO
			INNER JOIN	Persons50 P 				
													ON 		DO.[mapJobsID]			=		P.[mapJobsID]
													AND		DO.[PersonsID] 			= 		P.[PersonsID]
			INNER JOIN 	PersonCoverage50 	AS PC	
													ON 		PC.[mapJobsID] 			=		P.[mapJobsID]
													AND		PC.[PersonsID] 			=		P.[PersonsID]

			INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 		=		PC.[EmployersID]
													AND 	PROD.[ProductsID] 		= 		PC.[ProductsID]
			INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 		= 		PC.[EmployersID]
													AND 	OPT.[ProductsID] 		= 		PC.[ProductsID]
													AND 	OPT.[OptionsID] 		= 		PC.[OptionsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			PROD.[EmployerKey] = '13'
AND 		OPT.[EmployerKey] IN ('1','2','3','4','5')


-- Update Event Indicator
-- Product 13, Opt 98
UPDATE		DataOutMaryKayC04UnumESO
SET			[EventIndicator] =  CASE WHEN DO.[EventIndicator] = 'E' THEN 'M3'
									WHEN DO.[EventIndicator] = 'S' THEN 'M4'
								END
FROM		DataOutMaryKayC04UnumESO DO
			INNER JOIN	Persons50 P 				
													ON 		DO.[mapJobsID]			=		P.[mapJobsID]
													AND		DO.[PersonsID] 			= 		P.[PersonsID]
			INNER JOIN 	PersonCoverage50 	AS PC	
													ON 		PC.[mapJobsID] 			=		P.[mapJobsID]
													AND		PC.[PersonsID] 			=		P.[PersonsID]

			INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 		=		PC.[EmployersID]
													AND 	PROD.[ProductsID] 		= 		PC.[ProductsID]
			INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 		= 		PC.[EmployersID]
													AND 	OPT.[ProductsID] 		= 		PC.[ProductsID]
													AND 	OPT.[OptionsID] 		= 		PC.[OptionsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			PROD.[EmployerKey] = '13'
AND 		OPT.[EmployerKey] = '98'

-- Update Event Indicator
-- No Product 13 Person Coverage Record
UPDATE		DataOutMaryKayC04UnumESO
SET			[EventIndicator] = 	CASE WHEN DO.[EventIndicator] = 'E' THEN 'M3'
									WHEN DO.[EventIndicator] = 'S' THEN 'M4'
								END
FROM		DataOutMaryKayC04UnumESO DO
WHERE		DO.[mapJobsID] = @intJobsID
AND			DO.[EventIndicator] in ('E','S')

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		EECountry Mapping
*************************************************************************/
SET @varLogMsg = 'Additional Mapping - Country'

UPDATE	DO
SET		[EECountry] = 
			CASE
				WHEN [EEState] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EEState] = 'FC' THEN [EECountry]
				ELSE 'USA'
			END
FROM	DataOutMaryKayC04UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversion'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/

exec sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC04UnumESO', 'EEBasicLifeVolume'
exec sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC04UnumESO', 'MiscField1'


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	BEGIN
*/
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
/*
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

*/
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

	END
	
*/

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
/*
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
*/

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
/*
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/

--UPDATE FILENAME
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', 999
*/

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
/*
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
*/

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
