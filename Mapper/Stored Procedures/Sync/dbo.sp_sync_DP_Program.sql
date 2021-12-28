CREATE PROCEDURE stage.sp_sync_DP_Program
						(
						@intJobsID int
						)	


AS


/******************************************************************
Purpose :	This Proc will return the Program steps for a given JobsID

Inputs  :   JobID
		
Returns :   None

Authors	:	Richard W Collins		5/5/2006

History:	

Notes:		

Sample:

DECLARE @intJobsID as int

SET @intJobsID = xxx

EXEC sp_sync_DP_Program 	@intJobsID



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/******************************
Return all DataProcessorProgram steps for this job
******************************/
DECLARE @intJobsTypeID as int



SELECT @intJobsTypeID = ISNULL(mapJobsTypeID,0)
FROM	mapJobs
WHERE	mapJobsID = @intJobsID


SELECT	*
FROM	mapDataProcessorProgram mdpp
WHERE	mdpp.[mapJobsTypeID] = @intJobsTypeID
ORDER BY
	mdpp.[ProcessOrder] ASC
	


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
