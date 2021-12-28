CREATE PROCEDURE stage.sp_sync_JobSnapShot
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON

CREATE TABLE #JobSS
	(
	mapJobsID				int,
	Direction				varchar(5),
	TestMode				int,
	NextYearMode			int,
	OutboundChangesOnly		int,
	NextSchedule			varchar(30),
	ReSchedule				int,
	SourceServer			varchar(255),
	DestServer				varchar(255)
	)
	
INSERT INTO #JobSS	(mapJobsID) VALUES (@intJobsID)

--Direction
UPDATE	T
SET		Direction = J.Direction
FROM	#JobSS T
		INNER JOIN mapJobs J ON T.mapJobsID = J.mapJobsID


--Get the Source / Dest Server
UPDATE	T
SET		SourceServer = DisplayName
FROM	#JobSS T
		INNER JOIN mapJobs J ON T.mapJobsID = J.mapJobsID
		INNER JOIN mapServerAddresses SA ON SA.mapServerAddressesID = J.SourceServerAddressID


UPDATE	T
SET		DestServer = DisplayName
FROM	#JobSS T
		INNER JOIN mapJobs J ON T.mapJobsID = J.mapJobsID
		INNER JOIN mapServerAddresses SA ON SA.mapServerAddressesID = J.DestServerAddressID


--Test Mode Flag
--NextYear Mode
--Changes Only
UPDATE	T
SET		TestMode = P.TestMode,
		NextYearMode = P.NextYearMode,
		OutboundChangesOnly = P.OutboundChangesOnly
FROM	#JobSS T
		INNER JOIN mapJobsPrefs P ON T.mapJobsID = P.mapJobsID


--Next Schedule
--ReSchedule
UPDATE	T
SET		NextSchedule = CAST(CAST((JQ.ScheduledDate + ' ' + JQ.ScheduledTime) as datetime) as varchar),
		ReSchedule = JQ.ReSchedule
FROM	#JobSS T
		INNER JOIN mapJobsQueue JQ ON T.mapJobsID = JQ.mapJobsID
WHERE	JQ.Status = 1
		
		



SELECT	*
FROM	#JobSS


DROP TABLE #JobSS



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
