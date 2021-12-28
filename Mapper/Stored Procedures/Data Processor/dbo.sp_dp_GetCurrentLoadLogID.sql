CREATE PROCEDURE stage.sp_dp_GetCurrentLoadLogID
								(
								@intJobsID 							as int,
								@intLogLoadID						as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return the current mapFileLoadLogID for a
			job currently running

Inputs  :   JobID
		
Returns :   mapFileLoadLogID

Authors	:	Richard W Collins		Created		06/07/2006

History:	

Notes:		

Sample:

DECLARE		@intJobsID							int
DECLARE		@intLoadLogID						int


SET			@intJobsID			=	xxx

exec 	sp_dp_GetCurrentLoadLogID 	@intEmployersID, 
									@intJobsID,
									@intLoadLogID OUTPUT,


PRINT	(@intLoadLogID)


*******************************************************************/

DECLARE	@intError							int
DECLARE	@varMessage							varchar(255)
DECLARE	@varSPName							varchar(50)



/********************************************
DECLARE		@intJobsID							int
DECLARE		@intLoadLogID						int

SET			@intJobsID			=	xx
*********************************************/

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
SELECT 	@intLogLoadID = max(mapFileLoadLogID)
FROM	mapFileLoadLog
WHERE	mapJobsID = @intJobsID



		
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
			WHEN 1 THEN 'Error There was a Problem getting the mapFileLoadLogID for Job ' + CAST(@intJobsID as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
