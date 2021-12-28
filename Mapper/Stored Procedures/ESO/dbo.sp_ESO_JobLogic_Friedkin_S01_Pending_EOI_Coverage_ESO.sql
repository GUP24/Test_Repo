CREATE PROCEDURE stage.sp_ESO_JobLogic_Friedkin_S01_Pending_EOI_Coverage_ESO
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Anthony Bowman		10/29/2008

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 783
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Friedkin_S01_NY_Pending_EOI_Coverage_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 783
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE @tblPendingEOI Table
		(  
		PersonsID int,  
		PendingPersRecordID int,
		ProductBAFFCode varchar(20),
		OptionBAFFCode varchar(20)
		)
 

SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Friedkin_S01_Pending_EOI_Coverage_ESO'

/*************************************************************************
			Master Field #91
			Spouse Life Current Volume
	*************************************************************************/
	SET @varLogMsg = 'Default - SpouseVolLIFECurrentElection - MF #91'

	UPDATE	DO
	SET		[SpouseVolLIFECurrentElection] 	= 	ISNULL(PC.[Volume],0)
	FROM	DataOutESO DO
			INNER JOIN PersonCoverage66 PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]				
			INNER JOIN camProducts PROD
				ON	PROD.[EmployersID]	=	PC.[EmployersID]
				AND	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'15'
			INNER JOIN camOptions OPT
				ON	OPT.[EmployersID]	=	PC.[EmployersID]
				AND	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]	=	0
			LEFT JOIN AppPersonCoverageCampus APC
				ON	APC.[PersonsID]				= PPC.[PersonsID]
				AND APC.[AppPersonRecordID]		= PPC.[AppPersonRecordID]					
	WHERE	DO.[mapJobsID]	=	@intJobsID
	AND		ISNULL(APC.[eeApprovalFlagID],0)	!= 2	-- Disallow Pending Record if Approved Coverage record is rejected
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
			Master Field #92
			Spouse Life Requested Volume
	*************************************************************************/
	SET @varLogMsg = 'Default - SpouseVolLIFERequestedElection - MF #92'

	UPDATE	DO
	SET		DO.[SpouseVolLIFERequestedElection] 	= ISNULL(PPC.Volume,0)
	FROM 	DataOutESO DO
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
				AND PPC.[PersonsID]				= DO.[PersonsID]
				AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			INNER JOIN camProducts AS PROD
				ON  PROD.[EmployersID] 			= PPC.[EmployersID]
				AND PROD.[ProductsID] 			= PPC.[ProductsID]
				AND	PROD.[EmployerKey]			= '15'
			INNER JOIN camOptions AS OPT
				ON  OPT.[EmployersID] 			= PPC.[EmployersID]
				AND OPT.[ProductsID] 			= PPC.[ProductsID]
				AND OPT.[OptionsID] 			= PPC.[OptionsID]
				AND	OPT.[OptOutFlag]			= 0
			LEFT JOIN AppPersonCoverageCampus APC
				ON	APC.[PersonsID]				= PPC.[PersonsID]
				AND APC.[AppPersonRecordID]		= PPC.[AppPersonRecordID]				
	WHERE	DO.[mapJobsID] 						= @intJobsID 
	AND		ISNULL(APC.[eeApprovalFlagID],0)	!= 2	-- Disallow Pending Record if Approved Coverage record is rejected
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
			SP Amounts to be Underwritten
*************************************************************************/
	SET @varLogMsg = 'EE, SP, CH Amounts to be Underwritten'

	UPDATE	DO
	SET		DO.[SpouseVolLIFEUwtCoverage] 	= CAST(ISNULL(DO.[SpouseVolLIFERequestedElection],0) as decimal(18,2)) 		- CAST(ISNULL(DO.[SpouseVolLIFECurrentElection],0) as decimal(18,2))
			FROM 	DataOutESO DO
	WHERE	DO.[mapJobsID] 			= @intJobsID 
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		






/*************************************************************************
HEADER / TRAILER
*************************************************************************/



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
