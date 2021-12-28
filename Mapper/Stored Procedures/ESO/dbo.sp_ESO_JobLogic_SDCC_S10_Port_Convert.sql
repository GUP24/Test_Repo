CREATE PROCEDURE stage.sp_ESO_JobLogic_SDCC_S10_Port_Convert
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
Purpose :	This Proc will run Job ESO job logic for the SDCC S10 
			Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/10/2008 TD #3051 (BAEDI) and ITG #84364

			Gopala					08/07/2008 TD #3051 (BAEDI) and ITG #86536
									Added logic for SP AND CH Life current elections

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 1222
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_SDCC_S10_Port_Convert]	@intEmployersID, 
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
	SET		@intJobsID 			= 1222
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_SDCC_S10_Port_Convert'





/*************************************************************************
		Field X, 	Master Field #30 - Employee Basic Life Volume
		Field Z,    Master Field #46 - Employee Basic AD&D Volume
		Field AB, 	Master Field #32 - Employee Basic Life Eff date
*************************************************************************/

SET @varLogMsg = 'Employee Basic Life + AD&D Volume & Effective Date'

UPDATE	DO
SET		[EmployeeBasicLIFECoverage] 		= 	PC.[Volume],
		[EmployeeBasicADDCoverage] 			= 	PC.[Volume],
		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate]
		
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'15'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Field Y, 	Master Field #38 - Employee Supp Life
		Field AA, 	Master Field #53 - Employee Vol AD&D
*************************************************************************/

SET @varLogMsg = 'Employee Supp Life & Vol AD&D Volume'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection] 			= 	ISNULL(PC.[Volume],'0'),
		[EmployeeVolADDCurrentElection]				=	ISNULL(PC.[Volume],'0')
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			IN	('8','14')
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	
/*************************************************************************
		Field AC, Master Field #85 - EmployeeVolLTDEffectiveDate
*************************************************************************/

SET @varLogMsg = 'EmployeeVolLTDEffectiveDate'

UPDATE	DO
SET		[EmployeeVolLTDEffectiveDate] 		= 	PC.[CoverageBeginDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'6'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
		Field AE, 	Master Field #91  - SpouseVolLIFECurrentElection
		TD #3051
*************************************************************************/

SET @varLogMsg = 'Spouse Vol LIFE Current Election'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 		= 	ISNULL(PC.[Volume],'0'),
		[SpouseVolLIFEEffectiveDate]		=	PC.[CoverageChangeDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			IN	('16','17')
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
		Field AF, 	Master Field #101 - ChildVolLIFECurrentElection
		TD #3051
*************************************************************************/

SET @varLogMsg = 'Child Vol LIFE Current Election'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 			= 	ISNULL(PC.[Volume],'0'),
		[ChildVolLIFEEffectiveDate]				=	PC.[CoverageChangeDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			IN	('12','18')
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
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
