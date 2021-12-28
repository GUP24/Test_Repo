CREATE PROCEDURE stage.sp_JobLogic_Colorado_PERA_S22_Unum_ESO_New_Hire_Mailer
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
			from CoPERA to Unum ESO for the Confirmation Mailer

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				09/26/2007		Created per TD #2522 (BAEDI) 
		
			Gopala				11/01/2007		Modified per TD #2522
								Added logic to error out all Death status so that 
								it will not be sent.

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 68
SET		@intJobsID 			= 1104
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Colorado_PERA_S22_Unum_ESO_New_Hire_Mailer]	@intEmployersID, 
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

	SET 	@intEmployersID		= 68
	SET		@intJobsID 			= 1104
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Colorado_PERA_S22_Unum_ESO_New_Hire_Mailer'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1


SET @varLogMsg = 'DataOut Mapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

/*
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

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
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

/*
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc29'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc30'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc31'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc32'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc33'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc34'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc35'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc36'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc37'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc38'


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc45'	

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc46'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc47'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc48'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc49'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc50'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc51'
*/

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutPERAC05UnumESO', 'eeSocialSecurityNumber', '-', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0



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
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/**********************************************************************************************	
	 - Err out all except 'N' (new hires) and 'C' (Rehires)
	
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '1'
FROM	DataOutPERAC05UnumESO DO
JOIN	ArchiveDataOutPERAC05UnumESO ADO
		ON	DO.[MapperID]		=	ADO.[MapperID]
		AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		DO.[ActionFlag] NOT IN ('N', 'C')

/**********************************************************************************************	
	 - Err out Change records for non-rehires 
	   
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '2'
FROM	DataOutPERAC05UnumESO DO
JOIN	ArchiveDataOutPERAC05UnumESO ADO
		ON	DO.[MapperID]		=	ADO.[MapperID]
		AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
--		AND ADO.[AdditionalInformation] NOT IN ('1','3','4')
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		DO.[ActionFlag] IN ('C')
AND		DO.[AdditionalInformation] <> '14'

/**********************************************************************************************	
	 - Err out records with death status 
	 	Added 11/01/2007
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '3'
FROM	DataOutPERAC05UnumESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = '2'
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		DO.[ActionFlag] IS NOT NULL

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
