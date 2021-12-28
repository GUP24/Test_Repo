CREATE PROCEDURE [dbo].[sp_sync_JobsQueue_Last7Days]
				(
				@intJobsID 	as int
				)


AS


/******************************************************************
Purpose :   This Proc will return the Jobs Queue for the most recent 7 days scheduled (including future)

Inputs  :   JobID
		
Returns :   None

Authors	:   Richard W Collins      3/2/2015

History:	

Notes:		

Sample:

DECLARE	@intJobsID	int

SET @intJobsID = 3336

EXEC  	sp_sync_JobsQueue @intJobsID

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



SELECT 	*
FROM 	mapJobsQueue
WHERE	mapJobsID = @intJobsID
AND CAST(ScheduledDate as datetime) > DateAdd(dd,-8,Getdate())
ORDER BY
		CAST(ScheduledDate as datetime) DESC,
		CAST(ScheduledTime as datetime) DESC, 
		mapJobsFrequencyTypeID ASC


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
