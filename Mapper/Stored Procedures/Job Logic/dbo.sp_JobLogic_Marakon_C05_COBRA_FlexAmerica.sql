CREATE PROCEDURE stage.sp_JobLogic_Marakon_C05_COBRA_FlexAmerica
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
Purpose :	This Proc will run Job specific logic for the COBRA data feed 
			from Marakon to FlexAmerica

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins	12/30/2004

History:	Richard W Collins	12/30/2004		Created

			Thuy Bui			04/27/2005		We should use Marakon table instead of Belcan table.
			
			Thuy Bui			02/06/2006		Use sp_br_ArchiveDataOut_COBRA instead of sp_br_ArchiveDataOut
			
			Richard W Collins	05/23/2006		TD #1166 (BAEDI) and ITG #37427
												* Modified to use DP.NET
												* Modernized Setting COBRA flags in Campus
			
			Richard W Collins	07/24/2006		TD #922 (BAEDI) 
												Removed call to ZeroPad
												
			Thuy Bui			08/01/2006		TD #1536
												Marakon C05 - Mapping missing for coverage level id

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 66
SET		@intJobsID 			= 624
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Marakon_C05_COBRA_FlexAmerica] 	@intEmployersID, 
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

	SET 	@intEmployersID		= 66
	SET		@intJobsID 			= 624
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Marakon_C05_COBRA_FlexAmerica'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'DataOut Stored Procedure'
						
exec sp_DATAOUT_Marakon_C05_COBRA_FlexAmerica_NEW	@intEmployersID, 
													@intJobsID,
													@intLogLoadID
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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

EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'PrimaryInsuredsSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FirstDayafterLossCoverage',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'PrimaryInsuredDateOfBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'QualifyingEventDate',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'EventNotificationDate',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'EmployeeDateofHire',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'DateEligibilityNoticeSent',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'EnrollmentDate',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'LastPaymentDate',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'NextPaymentDueDate',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'OriginalCoverageStartDate',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember1DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember2DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember3DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember4DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember5DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember6DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember7DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember8DateofBirth',996
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC05FlexAmericaCOBRA', 'FamilyMember9DateofBirth',996

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
		
		EXEC sp_br_UpdateCOBRAFlags_2	@intEmployersID			=	@intEmployersID,
										@intJobsID				=	@intJobsID,
										@varDOTableName 		= 	'DataOutMarakonC05FlexAmericaCOBRA',
										@varErrorFlagFieldName 	= 	'ErrorFlag'

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	END
	
	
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
