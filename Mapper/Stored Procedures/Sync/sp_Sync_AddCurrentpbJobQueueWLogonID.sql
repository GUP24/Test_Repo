CREATE PROCEDURE [dbo].[sp_Sync_AddCurrentpbJobQueueWLogonID]
	(
		@intJobsID 	as int,
		@vcLogonID 	as varchar(50)
	)


AS

/******************************************************************
Purpose :	This Proc will add a current record in the job queue

Inputs  :   JobID
		
Returns :   None

Authors	:	Christopher Richards		07/10/2003

History:	Thuy Bui					09/26/2006

Notes:		

Sample:

exec 	[dbo].[sp_Sync_AddCurrentpbJobQueueWLogonID]	@intJobsID, @vcLogonID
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


IF @vcLogonID IS NULL SET @vcLogonID = 'UP\Mapper'

--Get the Date / Time Vars
SELECT	@varDate = CONVERT(varchar,GETDATE(),101),
		@varTime = LEFT(CONVERT(varchar, GETDATE(), 108), 5)
		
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
select	@intEmployersID,
		@intJobsID,
		@varDate,
		@varTime,
		@intFreq,
		1,
		0,
		@intTableID
*/
INSERT 	INTO mapJobsQueue
		(
		mapEmployersID,
		mapJobsID,
		ScheduledDate,
		ScheduledTime,
		mapJobsFrequencyTypeID,
		Status,
		Reschedule,
		TablesID,
		DataChangeDate,
		AuditLogonID
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@varDate,
		@varTime,
		@intFreq,
		10,
		0,
		@intTableID,
		GETDATE(),
		@vcLogonID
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
