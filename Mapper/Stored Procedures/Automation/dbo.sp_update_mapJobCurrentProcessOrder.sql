CREATE PROCEDURE [STAGE].[sp_update_mapJobCurrentProcessOrder]
(
	@intJobID int,
	@intCurrentPO int
)

AS

/******************************************************************
Purpose :	This Proc will Insert/Update mapJobCurrentProcessOrder
			with the current PO step being executed. When the 
			CurrentProcessOrder = -1 that means the job completed. 
Inputs  :   mapJobsID, CurrentProcessOrder
Returns :   None
Authors	:	Jeremy Gannaway		08/07/2012		QC# 161716
History	:	
Notes	:		
*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

IF EXISTS(SELECT mapJobID FROM mapJobCurrentProcessOrder WHERE mapJobID = @intJobID)
BEGIN
	UPDATE po
	SET CurrentProcessOrder = @intCurrentPO
	FROM mapJobCurrentProcessOrder po
	WHERE po.mapJobID = @intJobID
END
ELSE
BEGIN
	INSERT INTO mapJobCurrentProcessOrder (mapJobID, CurrentProcessOrder)
	SELECT @intJobID, @intCurrentPO
END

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