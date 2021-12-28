CREATE PROCEDURE stage.sp_get_VB_Groups
(
	@GroupName varchar(60),
	@RBCN varchar(64)
)

AS

/*************************************************************************
Purpose :	Returns VB Groups
Inputs	:	
Returns	:	None
Created	:	06/09/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT DISTINCT 
	 GroupID as "Group Identifier"
	,GroupName as "Group Name"
FROM voldmGroupProducts
WHERE (@GroupName IS NULL OR GroupName LIKE '%' + @GroupName + '%')
	AND (@RBCN IS NULL OR SourceAgreementID = @RBCN)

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
