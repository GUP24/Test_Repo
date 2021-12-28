CREATE PROCEDURE stage.sp_sync_DP_Steps
						(
						@intJobsID int
						)	


AS


/******************************************************************
Purpose :	This Proc will return the Program steps for a given JobsID

Inputs  :   JobID
		
Returns :   None

Authors	:	Richard W Collins		5/8/2006

History:	

Notes:		

Sample:

DECLARE @intJobsID as int

SET @intJobsID = xxx

EXEC sp_sync_DP_Steps 	@intJobsID



*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/******************************
Return all DataProcessorProgram steps for this job
******************************/
DECLARE @intJobsTypeID as int
DECLARE @intLoopCount as int
DECLARE @intTotalLoops as int
DECLARE @intDPPID as int



CREATE TABLE #tmpDPP
(
	RecordCount int Identity(1,1) NOT NULL,
	mapDataProcessorProgramID int NOT NULL
)


CREATE TABLE #tmpDP
(
		RecordCount int Identity(1,1) NOT NULL,
		mapDataProcessorProgramID	int NULL,
		ProgramStepDesc		varchar(255) NULL,
		mapDataProcessorID		 	int NULL,
		ProcessOrder				int NULL,
		DataProcessorCommandType 	varchar(255)	NULL,
		DataProcessorCommand		varchar(7000)	NULL,
		DestEnvironment				varchar(50)	NULL,
		Active						int	NULL
)


SELECT @intJobsTypeID = ISNULL(mapJobsTypeID,0)
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

INSERT INTO #tmpDPP (mapDataProcessorProgramID)
SELECT	mdpp.mapDataProcessorProgramID
FROM	mapDataProcessorProgram mdpp
WHERE	mdpp.[mapJobsTypeID] = @intJobsTypeID
ORDER BY
	mdpp.[ProcessOrder] ASC

SELECT	@intTotalLoops = Count(*)
FROM	#tmpDPP

SET @intLoopCount = 0	
print @intTotalLoops

WHILE @intLoopCount < @intTotalLoops
BEGIN
	SET @intLoopCount = @intLoopCount + 1
	
	INSERT INTO #tmpDP (mapDataProcessorProgramID, mapDataProcessorID,ProgramStepDesc,ProcessOrder,DataProcessorCommandType, DataProcessorCommand, DestEnvironment, Active)
	SELECT mdp.mapDataProcessorProgramID, mdp.mapDataProcessorID,mdpp.ProgramStepDesc,mdp.ProcessOrder, mdp.DataProcessorCommandType,mdp.DataProcessorCommand, mdp.DestEnvironment, mdp.Active
	FROM mapDataProcessor mdp
		INNER JOIN	#tmpDPP m on m.[mapDataProcessorProgramID] = mdp.[mapDataProcessorProgramID]
		INNER JOIN	mapDataProcessorProgram mdpp on mdpp.[mapDataProcessorProgramID] = m.[mapDataProcessorProgramID]
							 and mdpp.[mapjobsTypeID] = @intJobsTypeID
	WHERE m.RecordCount = @intLoopCount
	Order by mdp.[ProcessOrder]
	

	
END



SELECT *
FROM #tmpDP
Order by
	RecordCount ASC

	
DROP TABLE #tmpDP
DROP TABLE #tmpDPP



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
