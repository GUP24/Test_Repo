-- EXEC DBA.StageToDBO  


CREATE PROCEDURE [STAGE].[sp_ESO_br_Initialize_CVS_Caremark_S01_Pending_EOI]
        (  
		        @intJobsID    as int
        )  


AS


/******************************************************************
Purpose :	This Proc will run 

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala						07/30/2009 	TD#3523 (BAEDI) 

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


EXEC 	[dbo].[sp_ESO_br_Initialize_CVS_Caremark_S01_Pending_EOI]	@intEmployersID, 
																	@intJobsID,
																	@intLogLoadID,
																	@intTestMode,
																	@intAuditMode,
																	@intTrackChanges
*******************************************************************/


SET NOCOUNT ON

/**************************************************************************************
	Show Coverage Amounts for those Volumes with a Null partial change flag as zero
	OR those with an insufficient volume change
**************************************************************************************/


UPDATE	DO
SET		EmployeeVolLIFEUwtCoverage = 0,
		EmployeeVolLIFECurrentElection = 0,
		EmployeeVolLIFERequestedElection = 0
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag2] IS NULL
	
	
UPDATE	DO
SET		SpouseVolLIFEUwtCoverage = 0,
		SpouseVolLIFECurrentElection = 0,
		SpouseVolLIFERequestedElection = 0
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag3] IS NULL


UPDATE	DO
SET		ChildVolLIFEUwtCoverage = 0,
		ChildVolLIFECurrentElection = 0,
		ChildVolLIFERequestedElection = 0
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag4] IS NULL


/**************************************************************************************
	Show Coverage Amounts for those LTD Volumes with a Null partial change flag as zero
**************************************************************************************/
UPDATE	DO
SET		EmployeeVolLTDCurrentElection = 0,
		EmployeeVolLTDRequestedElection = 0
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag5] IS NULL
AND		DO.[EmployeeVolLTDRequestedElection] != '0'	


/**************************************************************************************
	Reset ActionFlags on zero contribution amounts
**************************************************************************************/

UPDATE	DO
SET		ActionFlag2 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EmployeeVolLIFEUwtCoverage] = '0'
AND		ISNULL(ActionFlag2,'') IN ('C','N')

UPDATE	DO
SET		ActionFlag3 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SpouseVolLIFEUwtCoverage] = '0'
AND		ISNULL(ActionFlag3,'') IN ('C','N')

UPDATE	DO
SET		ActionFlag4 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ChildVolLIFEUwtCoverage] = '0'
AND		ISNULL(ActionFlag4,'') IN ('C','N')

UPDATE	DO
SET		ActionFlag5 = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EmployeeVolLTDRequestedElection] = '0'
AND		ISNULL(ActionFlag5,'') IN ('C','N')



UPDATE	DO
SET		ActionFlag = NULL
FROM	DataOutESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(ActionFlag2,'') NOT IN ('C','N')
AND		ISNULL(ActionFlag3,'') NOT IN ('C','N')
AND		ISNULL(ActionFlag4,'') NOT IN ('C','N')
AND		ISNULL(ActionFlag5,'') NOT IN ('C','N')

SET NOCOUNT OFF



GO