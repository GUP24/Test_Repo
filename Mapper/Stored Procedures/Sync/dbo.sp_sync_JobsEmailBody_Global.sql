CREATE PROCEDURE [STAGE].[sp_sync_JobsEmailBody_Global]

AS

/******************************************************************
Purpose :	This Proc will return global data (mapjobsid = -1) for 
			the mapJobsEmailBody Table
Inputs  :   		
Returns :   
Authors	:	Jeremy Gannaway		12/01/2011
History	:	
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT	*
FROM	mapJobsEmailBody
WHERE	mapJobsID = -1

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

EXEC DBA.StageToDBO   

GO