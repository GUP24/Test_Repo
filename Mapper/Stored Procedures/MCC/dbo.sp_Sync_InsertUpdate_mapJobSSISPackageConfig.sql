CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobSSISPackageConfig
					(
						@mapJobID int,
						@ssisPackageName varchar(100),
						@ssisPackageConfigFile varchar(8000),
						@ProcessOrder int
					)


AS

/******************************************************************
Purpose :	This Proc will Insert/Update the mapJobSSISPackageConfig table
			when MCC syncs data between environments
Inputs  :   mapJobID, ssisPackageName ssisPackageConfigFile		
Returns :   None
Authors	:	Jeremy Gannaway		03/18/2011
History	:	Jeremy Gannaway		08/07/2012
				-Added column ProcessOrder
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

INSERT INTO mapJobSSISPackageConfig (
	 [mapJobID]
	,[ssisPackageName]
	,[ssisPackageConfigFile]
	,[ProcessOrder]
)
VALUES (
	 @mapJobID
	,@ssisPackageName
	,@ssisPackageConfigFile
	,@ProcessOrder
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
