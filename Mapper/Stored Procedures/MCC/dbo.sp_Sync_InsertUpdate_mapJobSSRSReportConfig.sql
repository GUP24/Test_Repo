CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobSSRSReportConfig
(
	@ID int,
	@mapJobID int,
	@mapSSRSReportID int,
	@ProcessOrder int,
	@ExportPathPrefix varchar(200),
	@ExportPath varchar(1000),
	@IsExportPathSql bit,
	@mapSSRSRenderFormatID int,
	@mapSSRSServerID int,
	@LogFullExportPathSql varchar(1000),
	@mapJobsFTPID int,
	@mapJobFileCompressionID int,
	@DataChangeDate datetime,
	@AuditLogonID varchar(50)
)
AS

/*************************************************************************
Purpose :	This Proc will Insert/Update the mapJobSSRSReportConfig table
			when MCC syncs data between environments
Inputs	:	
Returns	:	
Created	:	02/27/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

INSERT INTO mapJobSSRSReportConfig (
	 ID
	,mapJobID
	,mapSSRSReportID
	,ProcessOrder
	,ExportPathPrefix
	,ExportPath
	,IsExportPathSql
	,mapSSRSRenderFormatID
	,mapSSRSServerID
	,LogFullExportPathSql
	,mapJobsFTPID
	,mapJobFileCompressionID
	,DataChangeDate
	,AuditLogonID
)
VALUES (
	 @ID
	,@mapJobID
	,@mapSSRSReportID
	,@ProcessOrder
	,@ExportPathPrefix
	,@ExportPath
	,@IsExportPathSql
	,@mapSSRSRenderFormatID
	,@mapSSRSServerID
	,@LogFullExportPathSql
	,@mapJobsFTPID
	,@mapJobFileCompressionID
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
