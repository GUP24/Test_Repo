CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapAutoLoadConfig
(
	@mapAutoConfigID int,
	@mapClientID int,
	@mapJobsID int,
	@FilePath varchar(100),
	@FileName varchar(500),
	@IsActive int,
	@CopyFileToLoadLocation bit,
	@HasSubfolders bit
)
AS

/*************************************************************************
Purpose :	This Proc will Insert/Update the mapAutoLoadConfig table
			when MCC syncs data between environments
Inputs	:	
Returns	:	
Created	:	02/27/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

INSERT INTO mapAutoLoadConfig (
	 mapClientID
	,mapJobsID
	,FilePath
	,FileName
	,IsActive
	,CopyFileToLoadLocation
	,HasSubfolders
)
VALUES (
	 @mapClientID
	,@mapJobsID
	,@FilePath
	,@FileName
	,@IsActive
	,@CopyFileToLoadLocation
	,@HasSubfolders
)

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
