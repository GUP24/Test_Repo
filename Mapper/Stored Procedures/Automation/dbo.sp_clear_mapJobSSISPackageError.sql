CREATE PROCEDURE [STAGE].[sp_clear_mapJobSSISPackageError]
(
	@intJobID int,
	@intLoadLogID int
)

AS

/******************************************************************
Purpose :	This Proc will clear the error in the mapJobSSISPackageError
			table for the job and load log id passed in.			
Inputs  :   mapJobsID, mapFileLoadLogID
Returns :   None
Authors	:	Jeremy Gannaway		08/07/2012
History	:	
Notes	:		
*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

DELETE
FROM mapJobSSISPackageError
WHERE mapJobID = @intJobID
	AND mapFileLoadLogID = @intLoadLogID

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;
GO
EXEC dba.StageToDBO
GO