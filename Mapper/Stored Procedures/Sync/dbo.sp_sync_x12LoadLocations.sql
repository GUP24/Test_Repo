CREATE PROCEDURE stage.sp_sync_x12LoadLocations
	(
		@intJobsID 	as int
	)

AS

/******************************************************************
Purpose :	This Proc will return data from mapX12LoadLocations
Inputs  :   JobID		
Returns :   None
Authors	:	Jeremy Gannaway				08/13/2011
History	:
Notes	:
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT 	*
FROM 	mapX12LoadLocations
WHERE	mapJobsID = @intJobsID
ORDER BY mapX12LoadLocationsID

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
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
