CREATE PROCEDURE stage.sp_Util_Translate_Path_LFS_to_UNC
(
	@varPathIn varchar(8000),
	@varPathOut varchar(8000) OUTPUT
)

AS

/*************************************************************************
Purpose :	Translates a local file system (LFS) path to a uniform naming
			convention (UNC) path.  For example, C:\temp to \\server\temp
Inputs	:	varFilters - filterlist
Returns	:	
Created	:	03/02/2013
History	:	

*************************************************************************/
SET NOCOUNT ON

DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)
DECLARE @charDefaultDriveLetter char(1) = 'D'
DECLARE @varAppServerName varchar(50)

BEGIN TRY

IF(LTRIM(@varPathIn) LIKE @charDefaultDriveLetter + ':%')
BEGIN
	SELECT @varAppServerName = ServerName
	FROM mapServerAddresses
	WHERE mapServerAddressesID = 10

	SET @varPathOut = REPLACE(@varPathIn, @charDefaultDriveLetter + ':\', '\\' + @varAppServerName + '\')
END
ELSE
BEGIN
	SET @varPathOut = @varPathIn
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

go
dba.stagetodbo
go
