CREATE PROCEDURE stage.sp_ESO_JobLogic_SDCC_S01_Pending_EOI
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
Purpose :	This Proc will run Job ESO job logic for the SDCC S01 
			Pending EOI File

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/30/2008 	TD#3070 (BAEDI) and ITG #84364

History:	Richard W Collins		09/10/2009	TD#3571	(BAEDI) 
			Added logic for Spouse / Child Pending EOI new in 2009/10 plan year
			
			Gopala					09/15/2009	TD#3571	(BAEDI)
			Added logic to exclude Pending Persons Coverage Records if they have a coverage end date as they 
			aren't pending EOIs anymore.
			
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


EXEC 	[dbo].[sp_ESO_JobLogic_SDCC_S01_Pending_EOI]	@intEmployersID, 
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

DECLARE @varOEHireDate		varchar(20)
DECLARE @dteOEHireDate		datetime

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

SET @varStoredProc = 'sp_ESO_JobLogic_SDCC_S01_Pending_EOI'

/*************************************************************************
	Determine Job mode (CY/NY)
*************************************************************************/

DECLARE @intNextYear as int

SELECT	@intNextYear = [NextYearMode]
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID



/*************************************************************************
	Find Date to compare for determining New Hire in NY
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OE_NewHireDate', @varOEHireDate OUTPUT


SELECT @dteOEHireDate	 = cast(@varOEHireDate as datetime)


/*************************************************************************
		Master Field #110 - Event
		
		Custom Logic
*************************************************************************/
SET @varLogMsg = 'Custom Event Logic'

UPDATE	DO
SET		Event = CASE WHEN PPC.[eeEventID] IN (2,31) THEN 'A' ELSE 'O' END
FROM	DataOutESO DO
		INNER JOIN PersonCoverage66 AS PPC
			ON	PPC.[mapJobsID]				=	DO.[mapJobsID]
			AND	PPC.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]			=	PPC.[EmployersID]
			AND	PROD.[ProductsID]			=	PPC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'15'
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]			=	PPC.[EmployersID]
			AND	OPT.[ProductsID]			=	PPC.[ProductsID]
			AND	OPT.[OptionsID]				=	PPC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
		Check NY to set EmployeeVolLIFECurrentElection
*************************************************************************/

IF(@intNextYear = 1)
BEGIN

	/*************************************************************************
			Master Field #38
			Employee Life Current Volume = 100000 Product 8
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - NY - Product 8 = 100,000, New Hire'

	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	'100000'
	FROM	DataOutESO DO
			INNER JOIN Persons66 	P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
				AND	P.[HireDate]		>=	@dteOEHireDate
			INNER JOIN NextYearPersonCoverageCampus PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]
				AND PPC.[CoverageEndDate] IS NULL
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PPC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'8'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PPC.[ProductsID]
				AND	OPT.[OptionsID]		=	PPC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'2'
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Master Field #38
			Employee Life Current Volume = 100000 Product 14
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - NY - Product 14 = 100,000, New Hire'

	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	'100000'
	FROM	DataOutESO DO
			INNER JOIN Persons66 	P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
				AND	P.[HireDate]		>=	@dteOEHireDate
			INNER JOIN NextYearPersonCoverageCampus PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]
				AND PPC.[CoverageEndDate] IS NULL
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PPC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'14'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PPC.[ProductsID]
				AND	OPT.[OptionsID]		=	PPC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'2'
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	/*************************************************************************
			Master Field #38
			Employee Life Current Volume (Supp Life - Product 8, Opt 2)
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - NY - Product 8 Non-New Hire'
	
	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	ISNULL([EmployeeVolLIFECurrentElection],0) + ISNULL(PC.[Volume],0)
	FROM	DataOutESO DO
			INNER JOIN Persons66 	P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
				AND	P.[HireDate]		<	@dteOEHireDate	
			INNER JOIN PersonCoverage66 PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]
				AND PPC.[CoverageEndDate] IS NULL
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'8'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'2'
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



	/*************************************************************************
			Master Field #38
			Employee Life Current Volume (Supp Life - Product 14, Opt 2)
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - NY - Product 14 Non-New Hire'

	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	ISNULL([EmployeeVolLIFECurrentElection],0) + ISNULL(PC.[Volume],0)
	FROM	DataOutESO DO
			INNER JOIN Persons66 	P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
				AND	P.[HireDate]		<	@dteOEHireDate		
			INNER JOIN PersonCoverage66 PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]
				AND PPC.[CoverageEndDate] IS NULL
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'14'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'2'
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Master Field #38
			Employee Life Current Volume (Supp Life - Product 15)
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - NY - Product 15 Non-New Hire'

	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	ISNULL([EmployeeVolLIFECurrentElection],0) + ISNULL(PC.[Volume],0)
	FROM	DataOutESO DO
			INNER JOIN Persons66 	P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
				AND	P.[HireDate]		<	@dteOEHireDate		
			INNER JOIN PersonCoverage66 PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'15'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[OptOutFlag]	=	0
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

END
ELSE
BEGIN
	/*************************************************************************
			Master Field #38
			Employee Life Current Volume (Supp Life - Product 8, Opt 2)
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - Product 8'
	
	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	ISNULL([EmployeeVolLIFECurrentElection],0) + ISNULL(PC.[Volume],0)
	FROM	DataOutESO DO
			INNER JOIN PersonCoverage66 PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'8'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'2'
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



	/*************************************************************************
			Master Field #38
			Employee Life Current Volume (Supp Life - Product 14, Opt 2)
	*************************************************************************/
	SET @varLogMsg = 'EmployeeVolLIFECurrentElection - Product 14'

	UPDATE	DO
	SET		[EmployeeVolLIFECurrentElection]	= 	ISNULL([EmployeeVolLIFECurrentElection],0) + ISNULL(PC.[Volume],0)
	FROM	DataOutESO DO
			INNER JOIN PersonCoverage66 PC
				ON	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND	PC.[PersonsID]		=	DO.[PersonsID]
			INNER JOIN PendingPersCoverage66 PPC
				ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]
			INNER JOIN camProducts PROD
				ON	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'14'
			INNER JOIN camOptions OPT
				ON	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]
				AND	OPT.[EmployerKey]	=	'2'
	WHERE	DO.[mapJobsID]	=	@intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


END



/*************************************************************************
		Master Field #39
		Employee Vol Life Requested Election (Supp Life - Product 8, Opt 2)
*************************************************************************/
SET @varLogMsg = 'EmployeeVolLIFERequestedElection - Supp Life Addition - Product 8'

UPDATE	DO
SET		[EmployeeVolLIFERequestedElection]	= 	ISNULL(PPC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PendingPersCoverage66 PPC
			ON  PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '8'
		INNER JOIN camOptions AS OPT
			ON  OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[EmployerKey]			= '2'
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Master Field #39
		Employee Vol Life Requested Election (Supp Life - Product 14, Opt 2)
*************************************************************************/
SET @varLogMsg = 'EmployeeVolLIFERequestedElection - Supp Life Addition - Product 14'

UPDATE	DO
SET		[EmployeeVolLIFERequestedElection]	= 	ISNULL(PPC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PendingPersCoverage66 PPC
			ON  PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '14'
		INNER JOIN camOptions AS OPT
			ON  OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[EmployerKey]			= '2'
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
		Master Field #38 & 39 - Basic Life Portion
		Employee Life Current Volume (Basic Life)
*************************************************************************/
SET @varLogMsg = 'Master Field #38 & 39 - Basic Life Portion'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection]	= 	CASE WHEN @intNextYear = 0 THEN ISNULL([EmployeeVolLIFECurrentElection],0) + ISNULL(PC.[Volume],0) ELSE [EmployeeVolLIFECurrentElection] END,
		[EmployeeVolLIFERequestedElection]	=	ISNULL([EmployeeVolLIFERequestedElection],0) + ISNULL(PC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PersonCoverage66 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts PROD
			ON	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'15'
		INNER JOIN camOptions OPT
			ON	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		CAST(ISNULL(DO.[EmployeeVolLIFERequestedElection],0) as decimal(18,2))> 0.0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Set Current Election to zero if no Requested election
*************************************************************************/
SET @varLogMsg = 'Master Field #39 - Set Current Election to zero if no Requested election'

UPDATE	DO
SET		[EmployeeVolLIFECurrentElection]	= 	'0'
FROM	DataOutESO DO
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		CAST(ISNULL(DO.[EmployeeVolLIFERequestedElection],0) as decimal(18,2)) <= 0.0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Master Field #83 - Vol LTD Requested Election
		Employee Life Current Volume (Basic Life)
*************************************************************************/
SET @varLogMsg = 'Master Field #83 - EmployeeVolLTDRequestedElection'

UPDATE	DO
SET		[EmployeeVolLTDRequestedElection]	= 	'60'
FROM	DataOutESO DO
		INNER JOIN PendingPersCoverage66 PPC
			ON  PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '6'
		INNER JOIN camOptions AS OPT
			ON  OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[EmployerKey]			= '1'
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Master Field #69 - Vol STD Requested Election
		Employee Life Current Volume (Basic Life)
*************************************************************************/
SET @varLogMsg = 'Master Field #83 - EmployeeVolSTDRequestedElection'

UPDATE	DO
SET		[EmployeeVolSTDRequestedElection]	= 	'60'
FROM	DataOutESO DO
		INNER JOIN PendingPersCoverage66 PPC
			ON  PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '5'
		INNER JOIN camOptions AS OPT
			ON  OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
			AND	OPT.[EmployerKey]			= '1'
WHERE	DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




/*************************************************************************
		TD#3571
		Master Field #92
		Spouse Life Requested Volume
*************************************************************************/
SET @varLogMsg = 'SpouseVolLIFERequestedElection - MF #92 prod 16'

UPDATE	DO
SET		DO.[SpouseVolLIFERequestedElection] 	= ISNULL(PPC.Volume,0)
FROM 	DataOutESO DO
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '16'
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

SET @varLogMsg = 'SpouseVolLIFERequestedElection - MF #92 prod 17'

UPDATE	DO
SET		DO.[SpouseVolLIFERequestedElection] 	= ISNULL(PPC.Volume,0)
FROM 	DataOutESO DO
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '17'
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
		TD#3571
		Master Field #102
		Child Life Requested Volume
*************************************************************************/
SET @varLogMsg = 'ChildVolLIFERequestedElection - MF #102 - prod 18'

UPDATE	DO
SET		DO.[ChildVolLIFERequestedElection] 		= ISNULL(PPC.Volume,0)
FROM 	DataOutESO DO
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '18'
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

SET @varLogMsg = 'ChildVolLIFERequestedElection - MF #102 - prod 12'

UPDATE	DO
SET		DO.[ChildVolLIFERequestedElection] 		= ISNULL(PPC.Volume,0)
FROM 	DataOutESO DO
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
			AND	PPC.[eeElectionTypeID]		!= 16	-- No dependency EOI records
			AND PPC.[CoverageEndDate] IS NULL		-- Only Active pending records
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			= '12'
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
		TD#3571
		Master Field #91
		Spouse Life Current Volume
*************************************************************************/
SET @varLogMsg = 'SpouseVolLIFECurrentElection - MF #91 - prod 16'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 	= 	ISNULL(PC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PersonCoverage66 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]				
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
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
-- TD #3241
AND		ISNULL([SpouseVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'SpouseVolLIFECurrentElection - MF #91 - prod 17'

UPDATE	DO
SET		[SpouseVolLIFECurrentElection] 	= 	ISNULL(PC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PersonCoverage66 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]				
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'17'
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
-- TD #3241
AND		ISNULL([SpouseVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		TD#3571
		Master Field #101
		Child Life Current Volume
*************************************************************************/

SET @varLogMsg = 'SpouseVolLIFECurrentElection - MF #101 - prod 18'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 	= 	ISNULL(PC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PersonCoverage66 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]				
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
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
-- TD #3241
AND		ISNULL([ChildVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'SpouseVolLIFECurrentElection - MF #101 - prod 12'

UPDATE	DO
SET		[ChildVolLIFECurrentElection] 	= 	ISNULL(PC.[Volume],0)
FROM	DataOutESO DO
		INNER JOIN PersonCoverage66 PC
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PendingPersCoverageCampus PPC
			ON  PPC.[PersonsCoverageID]		= PC.[PersonsCoverageID]				
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'12'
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
-- TD #3241
AND		ISNULL([ChildVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		EE, SP, CH Amounts to be Underwritten
*************************************************************************/
SET @varLogMsg = 'EE, SP, CH Amounts to be Underwritten'

UPDATE	DO
SET		DO.[EmployeeVolLIFEUwtCoverage] = CAST(ISNULL(DO.[EmployeeVolLIFERequestedElection],0) as decimal(18,2)) 	- CAST(ISNULL(DO.[EmployeeVolLIFECurrentElection],0) as decimal(18,2)),
		DO.[SpouseVolLIFEUwtCoverage] 	= CAST(ISNULL(DO.[SpouseVolLIFERequestedElection],0) as decimal(18,2)) 		- CAST(ISNULL(DO.[SpouseVolLIFECurrentElection],0) as decimal(18,2)),
		DO.[ChildVolLIFEUwtCoverage] 	= CAST(ISNULL(DO.[ChildVolLIFERequestedElection],0) as decimal(18,2)) 		- CAST(ISNULL(DO.[ChildVolLIFECurrentElection],0) as decimal(18,2))
FROM 	DataOutESO DO
WHERE	DO.[mapJobsID] 			= @intJobsID 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	Set any Negative EELifeAmtToBeUnderwritten to Zero
*************************************************************************/
SET @varLogMsg = 'EE - Set any Negative EmployeeVolLIFEUwtCoverage to zero'

UPDATE	DO
SET		DO.[EmployeeVolLIFEUwtCoverage] = '0'
FROM	DataOutESO DO
WHERE	Cast(DO.[EmployeeVolLIFEUwtCoverage] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Set any Negative SPLifeAmtToBeUnderwritten to Zero
*************************************************************************/
SET @varLogMsg = 'SP - Set any Negative SpouseVolLIFEUwtCoverage to zero'

UPDATE	DO
SET		DO.[SpouseVolLIFEUwtCoverage] = '0'
FROM	DataOutESO DO
WHERE	Cast(DO.[SpouseVolLIFEUwtCoverage] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Set any Negative CHLifeAmtToBeUnderwritten to Zero
*************************************************************************/
SET @varLogMsg = 'CH - Set any Negative ChildVolLIFEUwtCoverage to zero'

UPDATE	DO
SET		DO.[ChildVolLIFEUwtCoverage] = '0'
FROM	DataOutESO DO
WHERE	Cast(DO.[ChildVolLIFEUwtCoverage] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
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
