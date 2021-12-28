create procedure stage.sp_DataIO_ESO_JobLogic_bSwift_USM_S10_Port_Convert
        (  
		        @intClientID		int,   
		        @intJobID			int,  
		        @intJobRunLogID		int,  
		        @intTestMode		int,  
		        @intAuditMode		int,  
		        @intTrackChanges	int  
        )  


AS


/******************************************************************
Purpose :	This proc will run Job ESO job logic for the USM S10 Port/Convert file

Inputs  :   ClientID
			JobID
			JobRunLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall				08/31/2011		QC#134089
	
History	:	Jeremy Gannaway			09/12/2011		QC#134089
			-Replaced PlanIds per QC
			Scott Powell			02/07/2017		QC#207195
			-Replaced PlanIds with Registry Entries

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varParamList			varchar(200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)
DECLARE @vcRegValue				varchar(255)  
DECLARE @runDate				datetime
declare @noTermsPastXDays	int

SET NOCOUNT ON

SET @varStoredProc = object_name(@@procid)

/******************************************************************
  Set Run Date
*******************************************************************/	
SET @varLogMsg = 'Set Run Date'	

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'JobRunDate',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @runDate = GetDate()
END
ELSE
BEGIN
	SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

/******************************************************************
  Set DataIO_ESO_PC_SendNoTermsPastXDays
*******************************************************************/	
SET @varLogMsg = 'Set DataIO_ESO_PC_SendNoTermsPastXDays'	

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'DataIO_ESO_PC_SendNoTermsPastXDays',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR isNumeric(@vcRegValue) = 0)
BEGIN
	SET @noTermsPastXDays = 0
END
ELSE
BEGIN
	SET @noTermsPastXDays = CONVERT(int, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	



/*************************************************************************
		Field V, 	Master Field #30 - Employee Basic Life Volume
		Field X,    Master Field #46 - Employee Basic AD&D Volume
		Field AD, 	Master Field #32 - Employee Basic Life Eff date
		Field AF, 	Master Field #33 - Employee Basic Life Loss of Coverage date
*************************************************************************/
SET @varLogMsg = 'Employee Basic Life + AD&D Volume & Effective Date'

UPDATE	DO
SET		[EmployeeBasicLIFEEffectiveDate]		= MC.[CoverageBeginDate],
		[EmployeeBasicLIFELossofCoverageDate]	= ISNULL(MC.[CoverageEndDate],DO.[TerminationDate])
FROM	DataIOESO AS DO
INNER JOIN mapJobsRegistry MJREE
	ON	MJREE.mapJobsID				= @intJobID
	AND MJREE.[KeyValue]			= 'SuppEE' 
INNER JOIN DataIOMemberCoverage MC
	ON  MC.[mapJobID] 				= DO.[mapJobID]
	AND MC.[mapClientID]			= DO.[mapClientID]
	AND MC.[MemberID]				= DO.[MemberID]
	AND MC.[mapDirectionFlag]		= 0
	AND	MC.[PendingCoverageFlag]	= 0
	AND	MC.[PlanID]					= MJREE.[Value]
--	AND	MC.[PlanID]					= '67478'
WHERE	DO.[mapJobID] 	= @intJobID
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
	
/*************************************************************************
		Field W, 	Master Field #38 - Employee Supp Life
		Field Y, 	Master Field #53 - Employee Vol AD&D
*************************************************************************/
SET @varLogMsg = 'Employee Supp Life & Vol AD&D Volume'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection] 	= ISNULL(MC.[CoverageAmount1],'0')
FROM	DataIOESO AS DO
INNER JOIN mapJobsRegistry MJREE
	ON	MJREE.mapJobsID				= @intJobID
	AND MJREE.[KeyValue]			= 'SuppEE' 
INNER JOIN DataIOMemberCoverage MC
	ON  MC.[mapJobID] 				= DO.[mapJobID]
	AND MC.[mapClientID]			= DO.[mapClientID]
	AND MC.[MemberID]				= DO.[MemberID]
	AND MC.[mapDirectionFlag]		= 0
	AND	MC.[PendingCoverageFlag]	= 0
	AND	MC.[PlanID]					= MJREE.[Value]
	and mc.CoverageEndDate > dateadd(dd,-1 * @noTermsPastXDays,@runDate)
--	AND	MC.[PlanID]					= '67478'
		--INNER JOIN PersonCoverage66 AS PC
		--	ON	PC.[mapJobID]				=	DO.[mapJobID]
		--	AND	PC.[MemberID]				=	DO.[MemberID]
		--INNER JOIN camProducts 		AS PROD	
		--	ON	PROD.[ClientID]			=	PC.[ClientID]
		--	AND	PROD.[ProductsID]			=	PC.[ProductsID]
		--	AND	PROD.[EmployerKey]			=	'14'
		--INNER JOIN camOptions		AS OPT
		--	ON	OPT.[ClientID]			=	PC.[ClientID]
		--	AND	OPT.[ProductsID]			=	PC.[ProductsID]
		--	AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobID] 	= @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	
/*************************************************************************
		Field Z, Master Field #91 - Spouse Supp Life
*************************************************************************/
SET @varLogMsg = 'Spouse Supp Life Volume'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 	= ISNULL(MC.[CoverageAmount1],'0')
FROM	DataIOESO AS DO
INNER JOIN mapJobsRegistry MJRSP
	ON	MJRSP.mapJobsID				= @intJobID
	AND MJRSP.[KeyValue]			= 'SuppSP' 
INNER JOIN DataIOMemberCoverage MC
	ON  MC.[mapJobID] 				= DO.[mapJobID]
	AND MC.[mapClientID]			= DO.[mapClientID]
	AND MC.[MemberID]				= DO.[MemberID]
	AND MC.[mapDirectionFlag]		= 0
	AND	MC.[PendingCoverageFlag]	= 0
	AND	MC.[PlanID]					= MJRSP.[Value]
	and mc.CoverageEndDate > dateadd(dd,-1 * @noTermsPastXDays,@runDate)
--	AND	MC.[PlanID]					= '71417'
		--INNER JOIN PersonCoverage66 AS PC
		--	ON	PC.[mapJobID]				=	DO.[mapJobID]
		--	AND	PC.[MemberID]				=	DO.[MemberID]
		--INNER JOIN camProducts 		AS PROD	
		--	ON	PROD.[ClientID]			=	PC.[ClientID]
		--	AND	PROD.[ProductsID]			=	PC.[ProductsID]
		--	AND	PROD.[EmployerKey]			=	'16'
		--INNER JOIN camOptions		AS OPT
		--	ON	OPT.[ClientID]			=	PC.[ClientID]
		--	AND	OPT.[ProductsID]			=	PC.[ProductsID]
		--	AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobID] 	= @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Field AA, Master Field #101 - Child Supp Life
*************************************************************************/
SET @varLogMsg = 'Child Supp Life Volume'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 	= ISNULL(MC.[CoverageAmount1],'0')
FROM	DataIOESO AS DO
INNER JOIN mapJobsRegistry MJRCH
	ON	MJRCH.mapJobsID				= @intJobID
	AND MJRCH.[KeyValue]			= 'SuppCH' 
INNER JOIN DataIOMemberCoverage MC
	ON  MC.[mapJobID] 				= DO.[mapJobID]
	AND MC.[mapClientID]			= DO.[mapClientID]
	AND MC.[MemberID]				= DO.[MemberID]
	AND MC.[mapDirectionFlag]		= 0
	AND	MC.[PendingCoverageFlag]	= 0
	AND	MC.[PlanID]					= MJRCH.[Value]
	and mc.CoverageEndDate > dateadd(dd,-1 * @noTermsPastXDays,@runDate)
--	AND	MC.[PlanID]					= '70845'
		--INNER JOIN PersonCoverage66 AS PC
		--	ON	PC.[mapJobID]				=	DO.[mapJobID]
		--	AND	PC.[MemberID]				=	DO.[MemberID]
		--INNER JOIN camProducts 		AS PROD	
		--	ON	PROD.[ClientID]			=	PC.[ClientID]
		--	AND	PROD.[ProductsID]			=	PC.[ProductsID]
		--	AND	PROD.[EmployerKey]			=	'18'
		--INNER JOIN camOptions		AS OPT
		--	ON	OPT.[ClientID]			=	PC.[ClientID]
		--	AND	OPT.[ProductsID]			=	PC.[ProductsID]
		--	AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobID] 	= @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
	
/*************************************************************************
		Field AB, 	Master Field #112 	- LTD Current Percentage
		Field AC, 	Master Field #113 	- LTD Current Benefit
		Field AE, 	Master Field #85 	- LTD Effective Date
*************************************************************************/
/*
SET @varLogMsg = 'Employee LTD Current Benefit & Effective Date'

UPDATE	DO
SET		[MiscField1]						= '66.6667',
		[MiscField2] 						= ISNULL(MC.[CoverageAmount1],'0'),
		[EmployeeVolLTDEffectiveDate]		= MC.[CoverageBeginDate]
FROM	DataIOESO AS DO
INNER JOIN DataIOMemberCoverage MC
	ON  MC.[mapJobID] 				= DO.[mapJobID]
	AND MC.[mapClientID]			= DO.[mapClientID]
	AND MC.[MemberID]				= DO.[MemberID]
	AND MC.[mapDirectionFlag]		= 0
	AND	MC.[PendingCoverageFlag]	= 0
	AND	MC.[PlanID]					IN ('69051','69052','69053','69054','69055','69056','69057','69058','69059','69060','69062','69063')
		--INNER JOIN PersonCoverage66 AS PC
		--	ON	PC.[mapJobID]				=	DO.[mapJobID]
		--	AND	PC.[MemberID]				=	DO.[MemberID]
		--INNER JOIN camProducts 		AS PROD	
		--	ON	PROD.[ClientID]			=	PC.[ClientID]
		--	AND	PROD.[ProductsID]			=	PC.[ProductsID]
		--	AND	PROD.[EmployerKey]			=	'55'
		--INNER JOIN camOptions		AS OPT
		--	ON	OPT.[ClientID]			=	PC.[ClientID]
		--	AND	OPT.[ProductsID]			=	PC.[ProductsID]
		--	AND	OPT.[OptionsID]				=	PC.[OptionsID]
WHERE	DO.[mapJobID] 	= @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/
				
	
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
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
