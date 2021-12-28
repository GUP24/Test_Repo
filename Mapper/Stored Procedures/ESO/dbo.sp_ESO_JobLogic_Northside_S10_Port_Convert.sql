CREATE PROCEDURE stage.sp_ESO_JobLogic_Northside_S10_Port_Convert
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
Purpose :	This Proc will run Job ESO job logic for the Northside S10 
			Port / Convert file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/27/2008 TD#3002 (BAEDI) and ITG #80144

History:	Anthony Bowman			TD #3782 
									Changes to Employee Basic Life Volume

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 1208
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_Northside_S10_Port_Convert]	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 1208
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Northside_S10_Port_Convert'





/*************************************************************************
		Field V, 	Master Field #30 - Employee Basic Life Volume  - TAB - TD #3782
		Field X,    Master Field #46 - Employee Basic AD&D Volume
		Field AD, 	Master Field #32 - Employee Basic Life Eff date
*************************************************************************/

SET @varLogMsg = 'Employee Basic Life + AD&D Volume & Effective Date'

UPDATE	DO
SET		[EmployeeBasicLIFECoverage] 		= 	CASE WHEN OPT.[EmployerKey] = '15' THEN '80000' 
													 WHEN OPT.[EmployerKey] = '28' THEN '50000'
													 ELSE '5000' END,
		[EmployeeBasicLIFEEffectiveDate]	=	PC.[CoverageBeginDate],
		[EmployeeBasicADDCoverage] 			= 	CASE WHEN OPT.[EmployerKey] = '15' THEN '80000' ELSE '5000' END
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'1'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Field W, 	Master Field #38 - Employee Supp Life
		Field Y, 	Master Field #53 - Employee Vol AD&D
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
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
			AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

	
/*************************************************************************
		Field Z, Master Field #91 - Spouse Supp Life
*************************************************************************/

SET @varLogMsg = 'Spouse Supp Life Volume'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 		= 	ISNULL(PC.[Volume],'0')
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
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Field AA, Master Field #101 - Child Supp Life
*************************************************************************/

SET @varLogMsg = 'Child Supp Life Volume'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 		= 	ISNULL(PC.[Volume],'0')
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
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Field AC, 	Master Field #113 	- LTD Current Benefit
		Field AE, 	Master Field #85 	- LTD Effective Date
*************************************************************************/

SET @varLogMsg = 'Employee LTD Current Benefit & Effective Date'

UPDATE	DO
SET		[MiscField1]						=	'66.6667',
		[MiscField2] 						= 	ISNULL(PC.[Volume],'0'),
		[EmployeeVolLTDEffectiveDate]		=	PC.[CoverageBeginDate]
FROM	DataOutESO AS DO
		INNER JOIN PersonCoverage66 AS PC
			ON	PC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID]			=	PC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'55'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID]			=	PC.[ProductsID]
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
