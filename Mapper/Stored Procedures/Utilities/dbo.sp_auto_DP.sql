
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_auto_DP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_auto_DP]
GO



CREATE PROCEDURE [dbo].[sp_auto_DP]
				(
					@intJobsID as int,
					@intJobsTypeID as int,
					@varSPJobLogic	as varchar(100),
					@intPOStep as int = 1					
				)


AS


/******************************************************************
Purpose :	This Proc will Convert a job to DP.NET State

Inputs  :   EmployersID
		
Returns :   None

Authors	:	Richard W Collins	06/19/2006

History:	
		
Notes:		

Sample:

exec 	[dbo].[sp_auto_DP]	xxx,x,'xxx',1
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intEmployersID int
DECLARE @varMSG			varchar(100)

/*
DECLARE @intJobsTypeID as int
DECLARE @intJobsID as int
DECLARE @intPOStep as int
DECLARE @varSPJobLogic as varchar(100)


SET @intJobsID = xxx
SET @intJobsTypeID = x
SET @intPOStep = x
SET @varSPJobLogic = 'sp_JobLogic_'
*/

/*************************************************************************
	Get EmployersID
*************************************************************************/
SET	@varMSG	= 'Get EmployersID'

SELECT 	@intEmployersID = mapEmployersID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF( ISNULL(@intEmployersID,0) = 0) 
BEGIN
	SET	@varMessage = 'Cannot find employersID for ' + cast(@intJobsID as varchar)
	RAISERROR(@varMessage, 16, 1)
	
	RETURN
END

/*************************************************************************
	Update mapJobs with JobTypeID
*************************************************************************/
SET	@varMSG	= 'Update mapJobs with JobTypeID'

UPDATE	mj
SET		mapJobsTypeID = @intJobsTypeID
FROM	mapJobs mj
WHERE	mj.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
	Update Process Order with DataProcessor Function
*************************************************************************/
SET	@varMSG	= 'Update Process Order with DataProcessor Function'

UPDATE 	mpo
SET		mapFunctionsID = 36,
		ProcessDescription = 'DataProcessor .NET'
FROM	mapProcessOrder mpo
WHERE	mpo.[mapJobsID] = @intJobsID
AND		mpo.[ProcessOrder] = @intPOStep
AND		mpo.[mapFunctionsID] = 2

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
	Set Registry Key for sp_JobLogic
*************************************************************************/
SET	@varMSG	= 'Set Registry Key for sp_JobLogic'
	
	
IF	EXISTS (
					SELECT 	* 
					FROM 	mapJobsRegistry
					WHERE	mapJobsID = @intJobsID
					AND		KeyValue = 'sp_JobLogic'
			)
	BEGIN

		UPDATE 	mjr
		SET		Value = @varSPJobLogic
		FROM	mapJobsRegistry mjr
		WHERE	mapJobsID = @intJobsID
		AND		KeyValue = 'sp_JobLogic'
	END
ELSE
	BEGIN
		INSERT INTO mapJobsRegistry(mapEmployersID, mapJobsID, KeyValue, Value)
		SELECT @intEmployersID, @intJobsID, 'sp_JobLogic', @varSPJobLogic
	END



/*************************************************************************
	Set Registry Key for RestoreArchiveFromLoadLogID
*************************************************************************/
SET	@varMSG	= 'Set Registry Key for RestoreArchiveFromLoadLogID'

IF	( EXISTS (
					SELECT 	* 
					FROM 	mapJobsRegistry
					WHERE	mapJobsID = @intJobsID
					AND		KeyValue = 'RestoreArchiveFromLoadLogID'
			) AND @intJobsTypeID = 1)
	BEGIN

		UPDATE 	mjr
		SET		Value = '-1'
		FROM	mapJobsRegistry mjr
		WHERE	mapJobsID = @intJobsID
		AND		KeyValue = 'RestoreArchiveFromLoadLogID'
	END
ELSE
	BEGIN
		INSERT INTO mapJobsRegistry(mapEmployersID, mapJobsID, KeyValue, Value)
		SELECT @intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', '-1'
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/*************************************************************************
	Set Registry Key for DP_LogDetail
*************************************************************************/
SET	@varMSG	= 'Set Registry Key for DP_LogDetail'

IF	EXISTS (
					SELECT 	* 
					FROM 	mapJobsRegistry
					WHERE	mapJobsID = @intJobsID
					AND		KeyValue = 'DP_LogDetail'
			)
	BEGIN

		UPDATE 	mjr
		SET		Value = '1'
		FROM	mapJobsRegistry mjr
		WHERE	mapJobsID = @intJobsID
		AND		KeyValue = 'DP_LogDetail'
	END
ELSE
	BEGIN
		INSERT INTO mapJobsRegistry(mapEmployersID, mapJobsID, KeyValue, Value)
		SELECT @intEmployersID, @intJobsID, 'DP_LogDetail', '1'
	END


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
			WHEN 1 THEN 'Error at ' + @varMSG
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO
