CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobBASPolicy
					(
						@mapJobID int,
						@basPolicyID varchar(8),
						@cpHistoricalDate datetime
					)


AS

/******************************************************************
Purpose :	This Proc will Insert/Update the mapJobBASPolicy table
			when MCC syncs data between environments
Inputs  :   mapJobID, basPolicyID, cpHistoricalDate		
Returns :   None
Authors	:	Jeremy Gannaway		03/18/2011
History	:	
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

INSERT INTO mapJobBASPolicy (
	 [mapJobID]
	,[basPolicyID]
	,[cpHistoricalDate]
)
VALUES (
	 @mapJobID
	,@basPolicyID
	,@cpHistoricalDate
)

IF @@ERROR != 0 
	BEGIN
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
