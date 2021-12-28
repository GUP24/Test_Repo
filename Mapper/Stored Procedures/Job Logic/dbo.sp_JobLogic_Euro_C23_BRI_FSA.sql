CREATE PROCEDURE [STAGE].[sp_JobLogic_Euro_C23_BRI_FSA]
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from Euro to BRI for FSA Annual Elections

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/05/2007	TD #2400 (BAEDI) and ITG #58326

History:	Gopala					12/12/2008	TD #3303
												Modified EmployerID Mapping. Removed Concatenation.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1069
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C23_BRI_FSA]		@intEmployersID, 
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

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 1069
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C23_BRI_FSA'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

-- Update EmployerID to From OrgField5 using carEuroBRIFSA conversion table

EXEC sp_br_Euro_EmployerIDValue @intJobsID, 'DataOutEuroC23BRIFSA', 'EmployerID'

/* TD #3303
-- Append OrgField5 to EmployerID 
UPDATE	DO
SET		EmployerID = DO.[EmployerID] + ISNULL(DO.[AdditionalInformation],'')
FROM	DataOutEuroC23BRIFSA DO
WHERE	DO.[mapJobsID] = @intJobsID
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC23BRIFSA', 'MemberID', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC23BRIFSA', 'EffectiveDate',	101, 	0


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
											@vcAdditionalClause	= 'AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''')',
											@intAddBackTerm		= 1,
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
	


/******************************************************************************************************
				Exclusion Logic
*******************************************************************************************************/	


		/*********************************************************
				Error out anyone who isn't a newhire, rehire
		*********************************************************/					
		SET @varLogMsg = 'Error Out Any Non-Newhires'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutEuroC23BRIFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		ISNULL(DO.[ActionFlag],'') != 'N'
							
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

		/*********************************************************
				Un-Error out anyone who had a class change from ineligible to eligible
		*********************************************************/					
		SET @varLogMsg = 'Clear Error Flag For Class Change From Ineligible To Eligible'
		
		UPDATE	DO
		SET		[ErrorFlag] = NULL
		FROM	DataOutEuroC23BRIFSA DO
					INNER JOIN ArchiveDataOutEuroC23BRIFSA ADO
										ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
										AND	ADO.[PersonsID]			=	DO.[PersonsID]
										AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
				
		WHERE	DO.[mapJobsID] = @intJobsID		
		AND		ISNULL(ADO.[ClassID],'') IN (11,17)
		AND		ISNULL(DO.[ClassID],'') NOT IN (11,17)
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
						
			
		/*********************************************************
				Un-Error out anyone who is a rehire
		*********************************************************/					
		SET @varLogMsg = 'Clear Error Flag For Class Change From Ineligible To Eligible'
		
		UPDATE	DO
		SET		[ErrorFlag] = NULL
		FROM	DataOutEuroC23BRIFSA DO
					INNER JOIN ArchiveDataOutEuroC23BRIFSA ADO
										ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
										AND	ADO.[PersonsID]			=	DO.[PersonsID]
										AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
										AND ADO.[DateofRehire]		!=	DO.[DateofRehire]
				
		WHERE	DO.[mapJobsID] = @intJobsID		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
									
			
			
			
	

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