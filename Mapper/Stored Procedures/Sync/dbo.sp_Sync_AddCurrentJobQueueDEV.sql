CREATE PROCEDURE stage.sp_Sync_AddCurrentJobQueueDEV
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will add a current record in the job queue for up to 6 minutes
			beyond the current time to allow for DEV stored procedures to be allowed access

Inputs  :   JobID
		
Returns :   None

Authors	:	Richard W Collins	TD #2722 (BAEDI) and ITG #69392

History:	

Notes:		

Sample:



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


DECLARE	@intJobQueueID	int
DECLARE	@intEmployersID	int
DECLARE	@varDate		varchar(30)
DECLARE	@varTime		varchar(30)
DECLARE	@intFreq		int
DECLARe	@intTableID		int


--Get the Date / Time Vars
SELECT	@varDate = CONVERT(varchar,GETDATE(),101),
		@varTime = LEFT(CONVERT(varchar,GETDATE(),114),5)
		

IF(CAST(RIGHT(@varTime,1) as int) < 5 AND CAST(RIGHT(@varTime,1) as int) > 0)
	SET @varTime = LEFT(@varTime,4) + '6'
ELSE	
	IF (CAST(RIGHT(@varTime,1) as int) = 0 OR CAST(RIGHT(@varTime,1) as int) = 5)
		SELECT @varTime = LEFT(CONVERT(varchar,DATEADD(n,6,CAST(@varTime as datetime)),114),5)
	ELSE
		SELECT @varTime = LEFT(CONVERT(varchar,DATEADD(n,11-CAST(RIGHT(@varTime,1) as int),CAST(@varTime as datetime)),114),5)
		

		
--Get the EmployersID
SELECT	@intEmployersID	 = mapEmployersID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

SELECT	@intJobQueueID = Max(mapJobsQueueID)
FROM	mapJobsQueue
WHERE	mapJobsID = @intJobsID


IF	@intJobQueueID IS NULL
	BEGIN
		SELECT	@intFreq = 10,
				@intTableID = 0
	END
ELSE
	BEGIN
		SELECT	@intFreq = mapJobsFrequencyTypeID,
				@intTableID = TablesID
		FROM	mapJobsQueue
		WHERE	mapJobsQueueID = @intJobQueueID
	END


--Insert the values into the Job Queue
/*
select		@intEmployersID,
	@intJobsID,
	@varDate,
	@varTime,
	@intFreq,
	1,
	0,
	@intTableID
*/
INSERT INTO mapJobsQueue
	(
	mapEmployersID,
	mapJobsID,
	ScheduledDate,
	ScheduledTime,
	mapJobsFrequencyTypeID,
	Status,
	Reschedule,
	TablesID
	)
VALUES
	(
	@intEmployersID,
	@intJobsID,
	@varDate,
	@varTime,
	@intFreq,
	1,
	0,
	@intTableID
	)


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
