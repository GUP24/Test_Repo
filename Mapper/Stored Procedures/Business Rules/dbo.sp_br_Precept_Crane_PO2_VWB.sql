create procedure stage.sp_br_Precept_Crane_PO2_VWB
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int, 
				@intLogLoadID as int
	    )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Precept-Crane PO2
			called from the sp_br_PayCycle registry key.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Bobby Viall		02/15/2010	

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int

SET 	@intEmployersID		= 107
SET		@intJobsID 			= 1110


EXEC 	[dbo].[sp_br_Precept_Crane_PO2_VWB]	@intEmployersID, 
											@intJobsID
											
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

	SET 	@intEmployersID		= 107
	SET		@intJobsID 			= 1110
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_br_Precept_Crane_PO2_VWB'


		
/*************************************************************************
	Modify EmploymentStatus field 
*************************************************************************/
BEGIN

		SET @varLogMsg = 'Update EmploymentStatus for Active EEs that are added back from the archive'
		
		UPDATE	DO
		SET		[EmploymentStatus] 		= 'Active'
		FROM	DataOutVWBPayCycle AS DO 
		INNER JOIN PersonsCampus PC 
			ON	DO.[mapJobsID]			= PC.[mapJobsID]
			AND DO.[PersonsID]			= PC.[PersonsID]
		WHERE	DO.[ActionFlag]			= 'T'
			AND	PC.[eePersonStatusID]	= 14
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
