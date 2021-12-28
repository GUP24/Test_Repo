CREATE PROCEDURE stage.sp_sync_JobsQueueDWC
					(
						@intJobsID 	as int
					)


AS

/******************************************************************
Purpose :	This Proc will return data for the mapJobsQueueDWC Table
Inputs  :   JobID		
Returns :   None
Authors	:	Jeremy Gannaway		04/12/2011
History	:	Jeremy Gannaway		12/28/2011
			-Added order by
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT	*
FROM	mapJobsQueueDWC
WHERE	mapJobID = @intJobsID
ORDER BY 
	JobIDToSchedule, 
	DayOfWeek, 
	CONVERT(DateTime, TimeOfDay)

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
