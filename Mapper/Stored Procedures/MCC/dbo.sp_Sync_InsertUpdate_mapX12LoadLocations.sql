CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapX12LoadLocations
	(
		@mapX12LoadLocationsID int, 
		@mapJobsID int, 
		@mapJobsFTPID int, 
		@FileDirectory varchar(1500), 
		@FileArchiveDirectory varchar(1500), 
		@FileName varchar(255), 
		@x12TransactionID int, 
		@Validate bit, 
		@ValidatorGuideline varchar(255), 
		@999FileName varchar(255), 
		@999TA1Segment bit, 
		@997FileName varchar(255), 
		@997TA1Segment bit
	)


AS


/******************************************************************
Purpose :	This Proc will insert a record into mapX12LoadLocations
Inputs  :   		
Returns :   None
Authors	:	Jeremy Gannaway				08/13/2011
History:	
Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

INSERT INTO [mapX12LoadLocations](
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
)
VALUES(
	@mapJobsID, 
	@mapJobsFTPID, 
	@FileDirectory, 
	@FileArchiveDirectory, 
	@FileName, 
	@x12TransactionID, 
	@Validate, 
	@ValidatorGuideline, 
	@999FileName, 
	@999TA1Segment, 
	@997FileName, 
	@997TA1Segment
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
	SELECT @varMessage = 'Error There was a problem inserting the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
