CREATE PROCEDURE stage.sp_mcc_Get_Config_Items
(
	@bitReadOnly bit = 0
)

AS

/*************************************************************************
Purpose :	Returns a list of configuration items to display in MCC
Inputs	:	
Returns	:	
Created	:	05/22/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT *
FROM mapSync 
WHERE (@bitReadOnly = 1 AND ReadOnlyApp = 1) OR @bitReadOnly = 0
ORDER BY 
	ListOrder,
	DisplayName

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
