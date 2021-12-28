-- EXEC DBA.StageToDBO  


CREATE PROCEDURE [STAGE].[sp_ESO_br_Initialize_Caseys_S01_Pending_EOI]
        (  
		        @intJobsID    as int
        )  


AS


/******************************************************************
Purpose :	This Proc will remove Coverage Amounts for those Volumes 
			with a Null partial change flag.

Inputs  :   JobID
			LoadLogID
		
Returns :   None

Authors	:	Gopala						07/30/2009 	TD#3523 (BAEDI) 

History:	Anthony Bowman				07/29/2010	QC#96075 (BAEDI)
										Remove LTD from EOI file.

Notes:		

Sample:

DECLARE	@intJobsID			int

SET		@intJobsID 			= 1306

EXEC 	[dbo].[sp_ESO_br_Initialize_Caseys_S01_Pending_EOI]	        @intJobsID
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
	DECLARE	@intJobsID			int

	SET		@intJobsID 			= 1323
*/

/**************************************************************************************
	TD#3532 (BAEDI)
	Added logic to remove Coverage Amounts for those Volumes with a Null partial change flag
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

--Removed QC #96075 - TAB
--UPDATE	DO
--SET		EmployeeVolLTDCurrentElection = 0
--		EmployeeVolLTDRequestedElection = 0
--FROM	DataOutESO DO
--WHERE	DO.[mapJobsID] = @intJobsID
--AND		DO.[ActionFlag5] IS NULL

SET NOCOUNT OFF

RETURN

GO