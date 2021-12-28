create PROCEDURE stage.sp_Sync_InsertUpdate_mapJobSSRSReportParameter
(
	@ID int,
	@mapJobID int,
	@mapSSRSReportID int,
	@ParameterName varchar(50),
	@ParameterValue varchar(1000),
	@IsParameterValueSql bit,
	@IsMultiValued bit,	
	@BurstmapJobDataConfigDetailID int,
	@BurstSP varchar(1000),
	@DataChangeDate datetime,
	@AuditLogonID varchar(50)
)
AS

/*************************************************************************
Purpose :	This Proc will Insert/Update the mapJobSSRSReportParameter table
			when MCC syncs data between environments
Inputs	:	
Returns	:	
Created	:	02/27/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

INSERT INTO mapJobSSRSReportParameter (
	 ID
	,mapJobID
	,mapSSRSReportID
	,ParameterName
	,ParameterValue
	,IsParameterValueSql
	,IsMultiValued
	,BurstmapJobDataConfigDetailID
	,BurstSP
	,DataChangeDate
	,AuditLogonID
)
VALUES (
	 @ID
	,@mapJobID
	,@mapSSRSReportID
	,@ParameterName
	,@ParameterValue
	,@IsParameterValueSql
	,@IsMultiValued
	,@BurstmapJobDataConfigDetailID,
	@BurstSP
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
