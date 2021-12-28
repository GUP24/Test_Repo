CREATE PROCEDURE stage.sp_sync_JobsSendDate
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

History	:	Bobby Viall					3/6/2013
				Updated the sort order to be more user friendly

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intTableID		int

SELECT	TOP 1 @intTableID = TablesID
FROM	mapJobsQueue
WHERE	mapJobsID	= @intJobsID
	AND	TablesID	> 0
ORDER BY
		CAST(ScheduledDate as datetime) DESC
				

SELECT 	*
FROM 	mapJobsSendDate
WHERE	TablesID	= @intTableID
ORDER BY
		CAST(SendDate as datetime) DESC,
		SendFlag 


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
			WHEN 1 THEN 'Error: There was a problem getting data from the mapJobsSendDate table.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
