CREATE PROCEDURE [dbo].[sp_sync_All_TableTypes]

AS

/******************************************************************
Purpose :	This Proc will look up all of the mapTableTypes
Inputs  :   None		
Returns :   None
Authors	:	Felipe De Jesus		05/17/2012
History	:	
Notes	:		
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT  *
FROM    mapTableTypes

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
