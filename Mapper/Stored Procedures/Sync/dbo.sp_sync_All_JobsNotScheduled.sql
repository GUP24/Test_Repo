   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_sync_All_JobNotScheduled]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_sync_All_JobNotScheduled]
GO



CREATE PROCEDURE dbo.sp_sync_All_JobNotScheduled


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



CREATE TABLE #tmpJobNS
	(
	mapEmployersID 		int,
	EmployerName		varchar(255),
	mapJobsID			int,
	JobName				varchar(255),
	ScheduledDateTime	datetime
	)
	
	
INSERT INTO	#tmpJobNS
		(
		mapEmployersID,
		EmployerName,
		mapJobsID,
		JobName
		)
(
SELECT	E.mapEmployersID,
		E.EmployerName,
		J.mapJobsID,
		J.JobName
FROM	mapEmployers	E
		INNER JOIN mapJobs J ON E.mapEmployersID = J.mapEmployersID
WHERE	J.ActiveJob = 1
)	
		

UPDATE	T
SET		ScheduledDateTime = CAST((JQ.ScheduledDate + ' ' + JQ.ScheduledTime) as datetime) 
FROM	#tmpJobNS T
		INNER JOIN mapJobsQueue JQ ON T.mapJobsID = JQ.mapJobsID
WHERE	JQ.Status = 1
		


SELECT	*
FROM	#tmpJobNS
WHERE	ScheduledDateTime IS NULL
ORDER BY 
		EmployerName,
		JobName
		


DROP TABLE #tmpJobNS

		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

