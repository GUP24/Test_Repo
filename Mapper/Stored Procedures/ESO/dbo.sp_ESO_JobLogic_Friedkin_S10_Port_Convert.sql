CREATE PROCEDURE stage.sp_ESO_JobLogic_Friedkin_S10_Port_Convert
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
Purpose :	This Proc will run Job ESO job logic for the Friedkin S10 
			Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/10/2008 TD #3169 (BAEDI) and ITG #93529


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
SET		@intJobsID 			= 1274
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_Friedkin_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 1274
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Friedkin_S10_Port_Convert'





/*************************************************************************
		Field X, 	Master Field #30 - Employee Basic Life Volume
		Field AB, 	Master Field #46 - Employee ADD Life Volume
		Field Y, 	Master Field #32 - Employee Basic Life Eff date
		Field AC, 	Master Field #32 - Employee ADD Life Eff date
		
*************************************************************************/

SET @varLogMsg = 'Employee Basic & ADD Life + Effective Date - Product 13'

UPDATE	DO
SET		[EmployeeBasicLIFECoverage] 		= 	ISNULL(PC.[Volume],'0'),
		[EmployeeBasicADDCoverage]			=	ISNULL(PC.[Volume],'0'),
		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate],
		[EmployeeBasicADDEffectiveDate]		=	PC.[CoverageBeginDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'13'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
		Field AA,	Master Field #38 - Employee Vol Life Volume
		Field Y, 	Master Field #32 - Employee Basic Life Eff date - Product 14 
					(If no Prod 13 date already present)
*************************************************************************/

SET @varLogMsg = 'Employee Vol Life + Effective Date - Product 14'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection]	= 	ISNULL(PC.[Volume],'0'),
		[EmployeeVolLIFEEffectiveDate]		=	ISNULL([EmployeeBasicLIFEEffectiveDate],PC.[CoverageBeginDate])
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Field AE,	Master Field #53 - Employee Basic ADD Current Volume
		Field AF, 	Master Field #55 - Employee Basic ADD Eff date - Product 8
*************************************************************************/

SET @varLogMsg = 'Employee Basic ADD & Effective Date - Product 8'

UPDATE	DO
SET		[EmployeeVolADDCurrentElection]		= 	ISNULL(PC.[Volume],'0'),
		[EmployeeVolADDEffectiveDate]		=	PC.[CoverageBeginDate]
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
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
	
	
	
	
/*************************************************************************
		Field AH, 	Master Field #91  - SpouseVolLIFECurrentElection
		Field AI, 	Master Field #93  - SpouseVolLIFEEffectiveDate
*************************************************************************/

SET @varLogMsg = 'Spouse Vol LIFE Current Election & EffectiveDate'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 		= 	ISNULL(PC.[Volume],'0'),
		[SpouseVolLIFEEffectiveDate]		=	PC.[CoverageBeginDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			= 	'15'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
		Field AK, 	Master Field #101 - ChildVolLIFECurrentElection
		Field AL, 	Master Field #103 - ChildVolLIFEEffectiveDate
*************************************************************************/

SET @varLogMsg = 'Child Vol LIFE Current Election'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 			= 	ISNULL(PC.[Volume],'0'),
		[ChildVolLIFEEffectiveDate]				=	PC.[CoverageBeginDate]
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
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	
	
/*************************************************************************
		Field AN, 	Master Field #96  - SpouseVolADDCurrentElection
		Field AO, 	Master Field #93  - SpouseVolADDEffectiveDate
*************************************************************************/

SET @varLogMsg = 'Spouse Vol ADD Current Election & EffectiveDate'

UPDATE	DO
SET		[SpouseVolADDCurrentElection] 		= 	ISNULL(PC.[Volume],'0'),
		[SpouseVolADDEffectiveDate]			=	PC.[CoverageBeginDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			= 	'9'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
	
/*************************************************************************
		Field AQ, 	Master Field #106  - ChildVolADDCurrentElection
		Field AR, 	Master Field #108  - ChildVolADDEffectiveDate
*************************************************************************/

SET @varLogMsg = 'Child Vol ADD Current Election & EffectiveDate'

UPDATE	DO
SET		[ChildVolADDCurrentElection] 		= 	ISNULL(PC.[Volume],'0'),
		[ChildVolADDEffectiveDate]			=	PC.[CoverageBeginDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			= 	'12'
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
