CREATE PROCEDURE stage.sp_ESO_JobLogic_CVS_Caremark_S01_Pending_EOI_Coverage_ESO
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed 
			from CVS_Caremark to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		TD #3448 (BAEDI) and ITG #102768

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 131
SET		@intJobsID 			= 1306
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_CVS_Caremark_S01_Pending_EOI_Coverage_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 131
	SET		@intJobsID 			= 1306
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/
 

SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_CVS_Caremark_S01_Pending_EOI_Coverage_ESO'


/*************************************************************************
		Master Field #83
		EmployeeVolLTDRequestedElection
*************************************************************************/

SET @varLogMsg = 'EmployeeVolLTDRequestedElection - MF #83'

UPDATE	DO
SET		[EmployeeVolLTDCurrentElection] 	= 	'0',
		[EmployeeVolLTDRequestedElection]	=	'60'
		
FROM	DataOutESO DO
		INNER JOIN PendingPersCoverage66 PC
			ON	PC.[mapJobsID]			=	DO.[mapJobsID]
			AND	PC.[PersonsID]			=	DO.[PersonsID]
			AND	PC.[eeElectionTypeID]	!= 16	-- No dependency EOI records
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]		=	PC.[EmployersID]
			AND	PROD.[ProductsID]		=	PC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'6'
		INNER JOIN camOptions OPT
			ON	OPT.[EmployersID]		=	PC.[EmployersID]
			AND	OPT.[ProductsID]		=	PC.[ProductsID]
			AND	OPT.[OptionsID]			=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]		=	0
		LEFT JOIN AppPersonCoverageCampus APC
			ON	APC.[PersonsID]				= PC.[PersonsID]
			AND APC.[AppPersonRecordID]		= PC.[AppPersonRecordID]	
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL(APC.[eeApprovalFlagID],0)	!= 2	-- Disallow Pending Record if Approved Coverage record is rejected
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		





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
