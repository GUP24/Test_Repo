create procedure stage.sp_br_DebugPoint
								(
								@intEmployersID as int, 
								@intJobsID 	as int,
								@varDebugMSG as varchar(200)
								)


AS


/******************************************************************
Purpose :	This Proc will insert a record into the mapJobMonitor table for debug purposes.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		01/16/2006

History:	

Notes:		

Sample:

exec 		sp_br_DebugPoint	xx, xxx 
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intJobsQueueID		int

SELECT @intJobsQueueID = mapJobsQueueID
FROM	mapJobsQueue
WHERE 	mapEmployersID 	= @intEmployersID
AND		mapJobsID		= @intJobsID
AND		Status 			= 5


INSERT INTO mapJobMonitor (mapJobsID, mapJobsQueueID, JobStatus, DateTimeStamp)
SELECT @intJobsID, @intJobsQueueID, @varDebugMSG, getdate()

	
	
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
			WHEN 1 THEN 'Error There was a Problem Inserting a record into the mapJobMonitor table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
