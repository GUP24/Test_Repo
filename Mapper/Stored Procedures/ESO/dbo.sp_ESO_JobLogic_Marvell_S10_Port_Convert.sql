CREATE PROCEDURE stage.sp_ESO_JobLogic_Marvell_S10_Port_Convert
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
Purpose :	This Proc will run Job ESO job logic for the Marvell S10 
			Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/05/2008 TD#2997 (BAEDI) and ITG #82435

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 109
SET		@intJobsID 			= 1212
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_Marvell_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 109
	SET		@intJobsID 			= 1212
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Marvell_S10_Port_Convert'




/*************************************************************************
		Field X, Z, AB 	Master Fields #30,32,46
		- EmployeeBasicLIFECoverage 
		- EmployeeBasicLIFEEffectiveDate
		- EmployeeBasicADDCoverage
*************************************************************************/

SET @varLogMsg = 'Fields X, Z, AB - Master Fields #30,32,46'

UPDATE	DO
SET		[EmployeeBasicLIFECoverage] 		= 	PC.[Volume],
		[EmployeeBasicLIFEEffectiveDate] 	= 	PC.[CoverageChangeDate],
		[EmployeeBasicADDCoverage]			=	PC.[Volume]
	
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'13'
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Field Y, 	Master Field #38 	- EmployeeVolLIFECurrentElection
*************************************************************************/

SET @varLogMsg = 'Field Y, Master Field #38 - EmployeeVolLIFECurrentElection'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection] 	= 	PC.[Volume] 
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'14'
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Field AC,AF 	Master Fields #53,112
		- EmployeeVolADDCurrentElection
		- MiscField1
		
*************************************************************************/

SET @varLogMsg = 'Field AC,AF - Master Fields #53,112'

UPDATE	DO
SET		[EmployeeVolADDCurrentElection] 	= 	PC.[Volume],
		[MiscField1]						= 	OPT.[EmployerKey]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'8'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]	
WHERE	DO.[mapJobsID] 	= @intJobsID
AND		DateAdd(yyyy,1,PC.[CoverageBeginDate]) < getdate()
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Field AD, 	Master Field #91 	- SpouseVolLIFECurrentElection
*************************************************************************/

SET @varLogMsg = 'Field AD, Master Field #91 - SpouseVolLIFECurrentElection'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 		= 	PC.[Volume] 
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'16'
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
		Field AE, 	Master Field #101 	- ChildVolLIFECurrentElection
*************************************************************************/

SET @varLogMsg = 'Field AE, Master Field #101 - ChildVolLIFECurrentElection'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 		= 	PC.[Volume] 
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'18'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]	
			AND	OPT.[OptOutFlag]			=	0
WHERE	DO.[mapJobsID] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

			
	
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
