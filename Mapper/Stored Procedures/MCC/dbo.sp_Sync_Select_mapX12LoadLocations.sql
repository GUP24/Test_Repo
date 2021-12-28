CREATE PROCEDURE stage.sp_Sync_Select_mapX12LoadLocations
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will select data from mapX12LoadLocations
Inputs  :   EmployersID
			JobID		
Returns :   None
Authors	:	Jeremy Gannaway				08/13/2011
History	:
Notes	:	
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT	[mapX12LoadLocationsID], 
		[mapJobsID], 
		[mapJobsFTPID], 
		[FileDirectory], 
		[FileArchiveDirectory], 
		[FileName], 
		[x12TransactionID], 
		[Validate], 
		[ValidatorGuideline], 
		[999FileName], 
		[999TA1Segment], 
		[997FileName], 
		[997TA1Segment]
FROM	[mapX12LoadLocations]
WHERE	mapJobsID = @intJobsID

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
