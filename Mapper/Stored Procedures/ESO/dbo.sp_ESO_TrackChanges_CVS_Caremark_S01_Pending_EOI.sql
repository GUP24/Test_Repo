CREATE PROCEDURE stage.sp_ESO_TrackChanges_CVS_Caremark_S01_Pending_EOI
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
			CVS/Caremark S01 Pending EOI file

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/02/2009 	TD#3523 (BAEDI) 

History:	Richard W Collins		07/27/2009	TD#3540 (BAEDI)
			Fix to Partial change analysis

			Richard W Collins		07/30/2009	TD#3542 (BAEDI)
			Removed logic for TD #3540 and placed in BR
			
			Gopala					10/19/2009	TD #3643
			Removed logic to check ActionFlag3 and ActionFlag4 for difference < 100000 (spouse and child)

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


EXEC 	[dbo].[sp_ESO_TrackChanges_CVS_Caremark_S01_Pending_EOI]	@intEmployersID, 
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

	SET 	@intEmployersID		= 1306
	SET		@intJobsID 			= 1229
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_CVS_Caremark_S01_Pending_EOI'


/*************************************************************************
	Set ActionFlags:

	ActionFlag2 = EE Life
	ActionFlag3 = SP Life
	ActionFlag4 = CH Life
*************************************************************************/
DECLARE @intmapFileFormatsID as int

SELECT 	@intmapFileFormatsID = mapFileFormatsID
FROM	mapJobsFileFormats
WHERE	mapJobsID = @intJobsID


-- Product -- Employee Life (EmployeeVolLIFEUwtCoverage)
SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag2 - Field EmployeeVolLIFEUwtCoverage'

EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
											@intJobsID, 
											@varActionFlagFieldName = 'ActionFlag2',		-- ActionFlag field Name
											@intCompareChangesFlag 	= 2,					-- CompareChanges 
											@intFileFormatsID		= @intmapFileFormatsID,	-- mapFileFormatsID 
											@intTablesID			= 721,					-- mapTablesID	
											@intAddBackTerm			= 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																

-- Product -- Spouse Life (SpouseVolLIFEUwtCoverage)
SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag3 - Field SpouseVolLIFEUwtCoverage'

EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
											@intJobsID, 
											@varActionFlagFieldName = 'ActionFlag3',		-- ActionFlag field Name
											@intCompareChangesFlag 	= 3,					-- CompareChanges 
											@intFileFormatsID		= @intmapFileFormatsID,	-- mapFileFormatsID 
											@intTablesID			= 721,					-- mapTablesID	
											@intAddBackTerm			= 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																														

-- Product -- Child Life (ChildVolLIFEUwtCoverage)
SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag4 - Field ChildVolLIFEUwtCoverage'

EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
											@intJobsID, 
											@varActionFlagFieldName = 'ActionFlag4',		-- ActionFlag field Name
											@intCompareChangesFlag 	= 4,					-- CompareChanges 
											@intFileFormatsID		= @intmapFileFormatsID,	-- mapFileFormatsID 
											@intTablesID			= 721,					-- mapTablesID	
											@intAddBackTerm			= 0							
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																														


-- Product -- LTD  (EmployeeVolLTDRequestedElection)
SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag5 - Field EmployeeVolLTDRequestedElection'

EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
											@intJobsID, 
											@varActionFlagFieldName = 'ActionFlag5',		-- ActionFlag field Name
											--TD#3540 (BAEDI)
											--@intCompareChangesFlag 	= 4,					-- CompareChanges 
											@intCompareChangesFlag 	= 5,					-- CompareChanges 
											@intFileFormatsID		= @intmapFileFormatsID,	-- mapFileFormatsID 
											@intTablesID			= 721,					-- mapTablesID	
											@intAddBackTerm			= 0							
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																														

-- Update ActionFlag based on Per-Product Changes
-- In order to report overall record change

-- Employee Life - If change resulted in zero Uwt Coverage then disregard

-- ActionFlag 2 
SET @varLogMsg = 'ActionFlag2 Logic - NULL changes with zero UwtCoverage'

UPDATE	DO
SET		ActionFlag2 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EmployeeVolLIFEUwtCoverage] = '0'
AND		ISNULL(ActionFlag2,'') IN ('C','N')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																																	

SET @varLogMsg = 'ActionFlag3 Logic - NULL changes with zero UwtCoverage'

UPDATE	DO
SET		ActionFlag3 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SpouseVolLIFEUwtCoverage] = '0'
AND		ISNULL(ActionFlag3,'') IN ('C','N')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																																					

SET @varLogMsg = 'ActionFlag4 Logic - NULL changes with zero UwtCoverage'

UPDATE	DO
SET		ActionFlag4 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ChildVolLIFEUwtCoverage] = '0'
AND		ISNULL(ActionFlag4,'') IN ('C','N')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																																									


/****************************************
	Mark ActionFlag as NULL for those volume changes less than 100000
*****************************************/

SET @varLogMsg = 'ActionFlag2 Logic - NULL changes less than 100000 UwtCoverage'

UPDATE	DO
SET		ActionFlag2 = NULL
FROM	DataOutESO DO
		INNER JOIN ArchiveDataOutESO ADO
			ON	DO.[mapJobsID] = ADO.[mapJobsID] 
			AND	DO.[PersonsID] = ADO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
AND		ABS(CAST(DO.[EmployeeVolLIFEUwtCoverage] as decimal(18,2)) - CAST(ADO.[EmployeeVolLIFEUwtCoverage] as decimal(18,2))) < 100000
AND		CAST(ADO.[EmployeeVolLIFEUwtCoverage] as decimal(18,2)) > 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																																	


/*
TD #3643
SET @varLogMsg = 'ActionFlag3 Logic - NULL changes less than 100000 UwtCoverage'

UPDATE	DO
SET		ActionFlag3 = NULL
FROM	DataOutESO DO
		INNER JOIN ArchiveDataOutESO ADO
			ON	DO.[mapJobsID] = ADO.[mapJobsID] 
			AND	DO.[PersonsID] = ADO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
AND		ABS(CAST(DO.[SpouseVolLIFEUwtCoverage] as decimal(18,2)) - CAST(ADO.[SpouseVolLIFEUwtCoverage] as decimal(18,2))) < 100000
AND		CAST(ADO.[SpouseVolLIFEUwtCoverage] as decimal(18,2)) > 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'ActionFlag4 Logic - NULL changes less than 100000 UwtCoverage'

UPDATE	DO
SET		ActionFlag4 = NULL
FROM	DataOutESO DO
		INNER JOIN ArchiveDataOutESO ADO
			ON	DO.[mapJobsID] = ADO.[mapJobsID] 
			AND	DO.[PersonsID] = ADO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
AND		ABS(CAST(DO.[ChildVolLIFEUwtCoverage] as decimal(18,2)) - CAST(ADO.[ChildVolLIFEUwtCoverage] as decimal(18,2))) < 100000
AND		CAST(ADO.[ChildVolLIFEUwtCoverage] as decimal(18,2)) > 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

SET @varLogMsg = 'ActionFlag5 Logic - NULL changes with zero EmployeeVolLTDRequestedElection'

UPDATE	DO
SET		ActionFlag5 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EmployeeVolLTDRequestedElection] = '0'
AND		ISNULL(ActionFlag5,'') IN ('C','N')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																																									


SET @varLogMsg = 'ActionFlag Logic Set based on ActionFlags 2,3,4,5'

UPDATE	DO
SET		ActionFlag = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(ActionFlag2,'') NOT IN ('C','N')
AND		ISNULL(ActionFlag3,'') NOT IN ('C','N')
AND		ISNULL(ActionFlag4,'') NOT IN ('C','N')
AND		ISNULL(ActionFlag5,'') NOT IN ('C','N')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR																																									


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
	AND		ISNULL(DO.[EmployeeVolLTDRequestedElection],'0') = '0'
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
