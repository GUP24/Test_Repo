CREATE PROCEDURE stage.sp_sync_All_Employers

AS

/******************************************************************
Purpose :	This Proc will return data for the Employers Table
Inputs  :   None		
Returns :   None
Authors	:	Felipe De Jesus		05/15/2012
History	:	
Notes	:		
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT EmployerName, mapEmployersID, SourceExternalID
FROM mapEmployers
WHERE mapEmployersID > 0 
ORDER BY EmployerName ASC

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
