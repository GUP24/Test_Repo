CREATE PROCEDURE stage.sp_br_Is_BATL_Job
							(
								@intJobID 			int,
								@intRtnValue		int OUTPUT
							)


AS


/******************************************************************
Purpose :	This Proc will determine if the job is a BATL job

Inputs  :   JobID
		
Returns :   0 - Not a BATL job
			1 - Job is a BATL job

Authors	:	Jeremy Gannaway		11/09/2010

History:	

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
DECLARE	@intJobTypeID		int


SET		@varSPName = 'sp_br_Is_BATL_Job'

SET		@varLogMsg = 'Determine if the job is a BATL job'

IF EXISTS (
	SELECT mjt.mapJobsTypeID
	FROM mapJobsType mjt
		INNER JOIN mapJobs mj
			ON mj.mapJobsID = @intJobID
			AND mj.mapJobsTypeID = mjt.mapJobsTypeID
	WHERE mapJobType LIKE ('%BATL%')
)
	SET @intRtnValue = 1
ELSE
	SET @intRtnValue = 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN



ERRORHANDLER:
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem determining if the job is a BATL job.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO
GO