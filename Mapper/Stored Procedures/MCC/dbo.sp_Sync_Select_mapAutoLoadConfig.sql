CREATE PROCEDURE stage.sp_Sync_Select_mapAutoLoadConfig
(
	@intEmployersID int,   
	@intJobsID int 
)
AS

/*************************************************************************
Purpose :	This Proc will return data for the mapAutoLoadConfig table
Inputs	:	
Returns	:	
Created	:	10/06/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT *
FROM mapAutoLoadConfig
WHERE mapJobsID = @intJobsID
	AND mapClientID = @intEmployersID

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

go
dba.stagetodbo
go
