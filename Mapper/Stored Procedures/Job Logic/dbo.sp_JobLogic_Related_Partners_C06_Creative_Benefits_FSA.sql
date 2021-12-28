CREATE PROCEDURE [Stage].[sp_JobLogic_Related_Partners_C06_Creative_Benefits_FSA]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data
			feed from Related Partners to Creative Benefits FSA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Authors	:	Hung Bui			03/11/2003

History:	Hung Bui			03/11/2003	Created

			Richard W Collins	07/31/2006	Modified  TD #922
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 35
SET		@intJobsID 			= 396
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Related_Partners_C06_Creative_Benefits_FSA]	@intEmployersID, 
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

DECLARE	@varTableName			varchar(100)
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 35
	SET		@intJobsID 			= 396
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Related_Partners_C06_Creative_Benefits_FSA'

SET	@varTableName = 'DataOutRelatedPartnersC06CreativeSubscriber'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_RelatedPartners_C06_Creative'

exec sp_DATAOUT_RelatedPartners_C06_Creative	@intEmployersID, 
												@intJobsID,
												@intLogLoadID
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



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

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'SSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'SSNOriginal'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DepositDate',				1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth',				1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate',					1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TermDate',					1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmploymentEffectiveDate',	1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ElectionEffectiveDate',	1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ElectionChangeDate',		1
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ElectionEndDate',			1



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
		/*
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

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
		
		/*********************************************
				CoverageEndDate
				Terminations will be sent once.
		*********************************************/
		UPDATE	DO
		SET		[ActionFlag] = 'T'
		FROM	DataOutRelatedPartnersC06CreativeSubscriber AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ElectionEndDate] IS NOT NULL
		
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutRelatedPartnersC06CreativeSubscriber AS DO
				INNER JOIN ArchiveDataOutRelatedPartnersC06CreativeSubscriberHistory AS ADOH
					ON ADOH.[MapperID] = DO.[MapperID]
					AND ISNULL(ADOH.[ElectionEndDate], '') = ISNULL(DO.[ElectionEndDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'T'
		AND		ADOH.[ActionFlag] = 'T'
		AND		DO.[ElectionEndDate] IS NOT NULL
		AND		ADOH.[ElectionEndDate] IS NOT NULL
		
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	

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
