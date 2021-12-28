   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ESO_JobLogic_Pitney_Bowes_S10_Port_Convert]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ESO_JobLogic_Pitney_Bowes_S10_Port_Convert]
GO



CREATE PROCEDURE [dbo].[sp_ESO_JobLogic_Pitney_Bowes_S10_Port_Convert]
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
Purpose :	This Proc will run Job ESO job logic for the 
			Pitney Bowes S10 Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/27/2008 TD#3046 (BAEDI) and ITG #82435

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 101
SET		@intJobsID 			= 1218
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_Pitney_Bowes_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 101
	SET		@intJobsID 			= 1218
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Pitney_Bowes_S10_Port_Convert'





/*************************************************************************
		EmployeeVolLIFECurrentElection - Product 15
*************************************************************************/

SET @varLogMsg = 'EmployeeVolLIFECurrentElection - Product 15'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection] 	= 	PC.[Volume],
		[EmployeeVolLIFEEffectiveDate]		= 	PC.[CoverageChangeDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'15'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]	
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		SpouseVolLIFECurrentElection - Product 16
*************************************************************************/

SET @varLogMsg = 'SpouseVolLIFECurrentElection - Product 16'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 	= 	PC.[Volume] 
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'16'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]	
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		ChildVolLIFECurrentElection - Product 18
*************************************************************************/

SET @varLogMsg = 'ChildVolLIFECurrentElection - Product 18'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 	= 	PC.[Volume] 
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'18'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]	
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		EmployeeBasicLIFECoverage - Product 13
*************************************************************************/

SET @varLogMsg = 'EmployeeBasicLIFECoverage - Product 13'

UPDATE	DO
SET		[EmployeeBasicLIFECoverage] 		= 	PC.[Volume]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'13'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]		
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



			
	
SET NOCOUNT OFF

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

