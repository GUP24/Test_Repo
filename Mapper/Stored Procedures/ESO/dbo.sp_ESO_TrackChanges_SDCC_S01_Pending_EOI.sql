CREATE PROCEDURE stage.sp_ESO_TrackChanges_SDCC_S01_Pending_EOI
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
Purpose :	This Proc will run Job ESO track change logic for the 
			SDCC S01 Pending EOI file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		08/12/2008 	TD#3070 (BAEDI) and ITG #86536

History:	Richard W Collins		10/22/2008	TD#3158 (BAEDI) and ITG #91060
			Added error condition to capture pending EOI which is approved 

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 1229
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_SDCC_S01_Pending_EOI]	@intEmployersID, 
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

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)



/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 1229
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_SDCC_S01_Pending_EOI'


/********************************************************************************************

	 	Pending EOI Elimination Logic
	 	
********************************************************************************************/	

	/*************************************************************************
		 Do not sent records with all zero volumes
	*************************************************************************/		
	SET @varLogMsg = 'Error #97 - Do not sent records with all zero volumes'

	UPDATE	DO
	SET		ErrorFlag = '97'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		ISNULL(DO.[EmployeeVolLIFEUwtCoverage],'0') = '0'
	AND		ISNULL(DO.[SpouseVolLIFEUwtCoverage],'0') = '0'
	AND		ISNULL(DO.[ChildVolLIFEUwtCoverage],'0') = '0'
	AND		ISNULL(DO.[EmployeeVolSTDRequestedElection],'0') = '0'
	AND		ISNULL(DO.[EmployeeVolLTDRequestedElection],'0') = '0'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
		 Do not sent records with all zero volumes
	*************************************************************************/		
	SET @varLogMsg = 'Error #96 - Do not sent records all zero volumes for Employee, Spouse and Child life and records marked as C'

	UPDATE	DO
	SET		ErrorFlag = '96'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		ISNULL(DO.[EmployeeVolLIFEUwtCoverage],'0') = '0'
	AND		ISNULL(DO.[SpouseVolLIFEUwtCoverage],'0') = '0'
	AND		ISNULL(DO.[ChildVolLIFEUwtCoverage],'0') = '0'
	AND		ActionFlag = 'C'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/********************************************************************************************

	 	END Pending EOI Elimination Logic
	 	
********************************************************************************************/						
	
SET NOCOUNT OFF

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
