CREATE PROCEDURE stage.sp_TrackChanges_834_Standard
								(
								@intEmployersID 	as int, 
								@intJobsID 		as int,
								@intTestMode 		as int,
								@intFileLoadLogID	as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	
			Nathan Johnson			6/10/2004	Modified
			Added : sp_TC_834_IncludeEntireTransactionForChangedMembers
				sp_TC_834_RemoveBlankSegments
				sp_TC_834_RemoveExpiredTermRecords

			Nathan Johnson			12/20/2004	Modified
			Added : sp_TC_834_RemoveOrphanedDependents

			Richard Collins			7/17/2008	Modified
			Added DP Logging


Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intLogLoadID as int 
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


SET @varStoredProc = 'sp_TrackChanges_834_Standard'

SET @varLogMsg = 'Starting 834 Track Changes'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  


/*****
Remove the Include in file flag for all the tables
*****/
IF	@intAuditMode != 1
	BEGIN
		SET @varLogMsg = 'Remove the Include in file flag for all the tables'
		
		EXEC sp_TrackChanges_834_NoInclude	@intEmployersID,
							@intJobsID,
							@intTestMode,
							@intFileLoadLogID
							
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  														
	END									

/****
Track Changes for each Loop in the 834
****/

SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2000'

EXEC sp_TrackChanges_834_Loop_2000	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  														



	
SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2100A'

EXEC sp_TrackChanges_834_Loop_2100A	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  																		


	
SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2100C'

EXEC sp_TrackChanges_834_Loop_2100C	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  																		


	
SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2100D'

EXEC sp_TrackChanges_834_Loop_2100D	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  																		
	


	
SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2100E'

EXEC sp_TrackChanges_834_Loop_2100E	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	
	
	
SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2100F'

EXEC sp_TrackChanges_834_Loop_2100F	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		


SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2100G'

EXEC sp_TrackChanges_834_Loop_2100G	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	
	
	
SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2200'

EXEC sp_TrackChanges_834_Loop_2200	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	


SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2300'

EXEC sp_TrackChanges_834_Loop_2300	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	
	


SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2310'

EXEC sp_TrackChanges_834_Loop_2310	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	
	


SET @varLogMsg = 'Completed sp_TrackChanges_834_Loop_2320'

EXEC sp_TrackChanges_834_Loop_2320	@intEmployersID,
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  			
	
	

/******** Remove any Segments that don't actually contain useful data. **********/

SET @varLogMsg = 'Completed sp_TC_834_RemoveBlankSegments'

EXEC sp_TC_834_RemoveBlankSegments @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  
	
	
-- Remove any term records whose term date is older than 'x' days. 
-- ('DaysToSendTerms' registry key)     
-- or ALL terms if the PositiveOnlyFile = 1 registry key is present.                              
SET @varLogMsg = 'Completed sp_TC_834_RemoveExpiredTermRecords'

EXEC sp_TC_834_RemoveExpiredTermRecords 	@intEmployersID,@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		


/*****  Send entire enrollment transaction for any records marked as 'changed'.  *****/
IF	@intAuditMode != 1
	BEGIN
		
		SET @varLogMsg = 'Completed sp_TC_834_IncludeEntireTransactionForChangedMembers'
		
		EXEC sp_TC_834_IncludeEntireTransactionForChangedMembers 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
	END									


/*****  Remove any Dependent Records that still appear on the file without a Subscriber  *****/

SET @varLogMsg = 'Completed sp_TC_834_RemoveOrphanedDependents'
EXEC sp_TC_834_RemoveOrphanedDependents	@intEmployersID,@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		

/******** Convert any Dates that are invalid after they were added back **********/
SET @varLogMsg = 'Completed sp_br_ChangeDateFormat_For_Job'

EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, 'DataOut834DTP', 'DTP03_Date_Time_Period', 112
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
