CREATE PROCEDURE stage.sp_Sched_EnableDisable
								(
								@intEnableJob	as int,
								@intJobsID 		as int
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

DECLARE	@intJobsQueueID	int

SET NOCOUNT ON

IF	@intEnableJob = 1
	BEGIN
	
	/*****************************
		Disable the Active Job
	******************************/
	
	/*Get the JobQueueID for the Disabled Job */
	SELECT	TOP 1 @intJobsQueueID = mapJobsQueueID
	FROM	mapJobsQueue
	WHERE	mapJobsID = @intJobsID
	AND		Status = -100
	ORDER BY
		CAST(ScheduledDate AS datetime) DESC,
		CAST(ScheduledTime AS datetime) DESC
		
	/*Update the Status Back to Active*/
	UPDATE	MJQ
	SET		Status = 1
	FROM	mapJobsQueue as MJQ
	WHERE	mapJobsID = @intJobsID
	AND		mapJobsQueueID = @intJobsQueueID

	IF 	@@ROWCOUNT = 0
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END


	END
ELSE
	BEGIN
	
	/*****************************
		Disable the Active Job
	******************************/
	
	/*Get the JobQueueID for the Active Job */
	SELECT	TOP 1 @intJobsQueueID = mapJobsQueueID
	FROM	mapJobsQueue
	WHERE	mapJobsID = @intJobsID
	AND		Status = 1
	ORDER BY
		CAST(ScheduledDate AS datetime) DESC,
		CAST(ScheduledTime AS datetime) DESC

	IF @intJobsQueueID IS NOT NULL
		BEGIN
	
		--Disable the Job with a -100 Status		
		UPDATE	MJQ
		SET		Status = -100
		FROM	mapJobsQueue as MJQ
		WHERE	mapJobsID = @intJobsID
		AND		mapJobsQueueID = @intJobsQueueID

		IF 	@@ROWCOUNT = 0
			BEGIN
				SET @intError = 2
				GOTO ERRORHANDLER
			END
	
		END
	
	END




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
			WHEN 1 THEN 'There was an Error in the SP'
			WHEN 2 THEN 'The Job ' + CAST(@intJobsID as varchar) + ' Could not Be Disabled'
			WHEN 3 THEN 'The Job ' + CAST(@intJobsID as varchar) + ' Could not Be Enabled'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
