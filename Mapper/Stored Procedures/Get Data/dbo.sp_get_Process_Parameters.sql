CREATE PROCEDURE stage.sp_get_Process_Parameters
(
	@intJobID int,
	@intClientID int,
	@varFileName varchar(255) = NULL output,
	@varArguments varchar(255) = NULL output
)
AS
/*************************************************************************
Purpose :	Return parameters for the ProcessExecutor plugin
Inputs	:	
Returns	:	
Created	:	06/11/2013
History	:	

*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

/*************************************************************************
 Get ProcessExecutor_FileName registry key
*************************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'ProcessExecutor_FileName',							
							@varFileName OUTPUT

IF(@varFileName IS NULL)
BEGIN
	SET @varMessage = 'The registry key ProcessExecutor_FileName is not defined or does not exist!'
	RAISERROR(@varMessage, 16, 1)
END

/*************************************************************************
 Get ProcessExecutor_Arguments registry key
*************************************************************************/
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'ProcessExecutor_Arguments',							
							@varArguments OUTPUT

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
