CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobFileCleanupConfig
(
	@mapJobFileCleanupConfigID bigint,
	@mapJobID int,
	@CleanupInboundFiles bit,
	@CleanupOutboundFiles bit,
	@CleanDataFolder bit,
	@FileNamePattern varchar(50),
	@KeepLastXFiles int,
	@DataChangeDate datetime,
	@AuditLogonID varchar(50)
)
AS

/*************************************************************************
Purpose :	This Proc will Insert/Update the mapJobFileCleanupConfig table
			when MCC syncs data between environments
Inputs	:	
Returns	:	
Created	:	08/02/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

INSERT INTO mapJobFileCleanupConfig (
	 mapJobID
	,CleanupInboundFiles
	,CleanupOutboundFiles
	,CleanDataFolder
	,FileNamePattern
	,KeepLastXFiles
	,DataChangeDate
	,AuditLogonID
)
VALUES (
	 @mapJobID
	,@CleanupInboundFiles
	,@CleanupOutboundFiles
	,@CleanDataFolder
	,@FileNamePattern
	,@KeepLastXFiles
	,GETDATE()
	,SUSER_SNAME()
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
