CREATE PROCEDURE stage.sp_insert_SI_Adhoc_Report
(
	@BASReportID int,
	@BASRunDate date,
	@ReportType varchar(20),
	@ProductType varchar(20),
	@Takeovers varchar(20),
	@Policy varchar(20),
	@SSNDisplay varchar(20),
	@PayGroupFilter varchar(200),
	@DivisionFilter varchar(200),
	@PegChoiceFilter varchar(200),
	@ReportGroupFilter varchar(200),
	@ReportLocationFilter varchar(200),
	@NoteCodeFilter varchar(100),
	@GroupByClaimStatus bit,
	@PaylistReportType varchar(20),
	@mapSiReportRecipientID int,
	@Adhoc bit = 1,
	@mapSiReportConfigID int = NULL output,
	@mapSiReportAuditLogID int = NULL output,
	@varReportServerUrl varchar(200) = NULL output,
	@varReportPath varchar(1000) = NULL output,
	@varReportFormat varchar(50) = NULL output
)

AS

/*************************************************************************
Purpose :	Inserts report parameters for adhoc reports
Inputs	:	Parameters for SI adhoc reports
Returns	:	The mapSiReportConfigID of the inserted report config
Created	:	02/16/2013
History	:	

*************************************************************************/
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @tmp					TABLE (ID INT)
DECLARE @mapQueueParameterID	INT
DECLARE @intMasterReportJob		INT

BEGIN TRY
/*************************************************************************
 Get ProductType and Policy
*************************************************************************/
SELECT
	 @ProductType = ProductLine
	,@Policy = PolicyNumber
FROM ociReportRequest
WHERE ReportID = @BASReportID
	AND RunDate = @BASRunDate

/*************************************************************************
 Insert SI Parameters into mapSiReportConfig
*************************************************************************/
INSERT INTO mapSiReportConfig
(
	 BASReportID
	,BASRunDate
	,ReportType
	,ProductType
	,Takeovers
	,Policy
	,SSNDisplay
	,PayGroupFilter
	,DivisionFilter
	,PegChoiceFilter
	,ReportGroupFilter
	,ReportLocationFilter
	,NoteCodeFilter
	,GroupByClaimStatus
	,PaylistReportType
	,mapSiReportRecipientID
	,Adhoc
	,CreateLogonID
	,DataChangeDate
	,AuditLogonID
)
OUTPUT Inserted.mapSiReportConfigID INTO @tmp
SELECT
	 @BASReportID
	,@BASRunDate
	,@ReportType
	,ISNULL(@ProductType,'')
	,ISNULL(@Takeovers,'')
	,ISNULL(@Policy,'')
	,ISNULL(@SSNDisplay,'')
	,@PayGroupFilter
	,@DivisionFilter
	,@PegChoiceFilter
	,@ReportGroupFilter
	,@ReportLocationFilter
	,@NoteCodeFilter
	,@GroupByClaimStatus
	,@PaylistReportType
	,@mapSiReportRecipientID
	,@Adhoc
	,SUSER_SNAME()
	,GETDATE()
	,SUSER_SNAME()

SELECT TOP 1 @mapSiReportConfigID = ID
FROM @tmp
DELETE @tmp
/*************************************************************************
 Create mapSiReportAuditLogID
*************************************************************************/
INSERT INTO mapSiReportAuditLog (mapSiReportConfigID)
OUTPUT Inserted.mapSiReportAuditLogID INTO @tmp
SELECT @mapSiReportConfigID

SELECT TOP 1 @mapSiReportAuditLogID = ID
FROM @tmp
DELETE @tmp
/*************************************************************************
 Create mapQueueParameter and Setup Parameters
*************************************************************************/
INSERT INTO mapQueueParameterIdGenerator (DataChangeDate)
OUTPUT Inserted.mapQueueParameterId INTO @tmp
SELECT GETDATE()

SELECT TOP 1 @mapQueueParameterID = ID
FROM @tmp
DELETE @tmp

INSERT INTO mapQueueParameter 
(	
	mapQueueParameterId
   ,mapQueueParameterTypeId
   ,ParameterName
   ,ParameterValue
   ,ParameterSqlDataType
   ,ValidateParameterValue
   ,IsParameterValueSql
)
SELECT 	
	 @mapQueueParameterID		--mapQueueParameterId
	,1							--mapQueueParameterTypeId
	,'intSiReportAuditLogID'	--ParameterName
	,@mapSiReportAuditLogID		--ParameterValue
	,'int'						--ParameterSqlDataType
	,0							--ValidateParameterValue
	,0							--IsParameterValueSql
	
/*************************************************************************
 Queue Job that Corresponds with Report Type
*************************************************************************/
SELECT @intMasterReportJob = MasterJob
FROM mapSiReportMasterJob
WHERE ReportType = @ReportType
	AND ISNULL(PaylistReportType,'') = ISNULL(@PaylistReportType, '')

DECLARE @Date char(10)
DECLARE @Time char(11)

SELECT 
	 @Date = CONVERT(varchar, GETDATE(), 101)
	,@Time = CONVERT(varchar, DATEADD(MINUTE, 1, GETDATE()), 108)

EXEC sp_insert_JobsQueue_With_Parameter
	@intMasterReportJob,	--@intJobID
	@Date,					--@ScheduledDate
	@Time,					--@ScheduledTime
	10,						--@mapJobsFrequencyTypeID
	0,						--@ReSchedule
	NULL,					--@TablesID
	NULL,					--@WaitingOnEvent
	NULL,					--@mapEventID
	NULL,					--@AutomateFileName
	@mapQueueParameterID	--@mapQueueParameterID

/*************************************************************************
 Get Report Information
*************************************************************************/
SELECT 
	@varReportFormat = RF.SSRSRenderFormat, 
	@varReportPath = R.ReportPath, 
	@varReportServerUrl = RS.ReportServerUrl
FROM mapJobSSRSReportConfig RC
	INNER JOIN mapSSRSRenderFormat RF
		ON RC.mapSSRSRenderFormatID = RF.mapSSRSRenderFormatID
	INNER JOIN mapSSRSReport R
		ON RC.mapSSRSReportID = R.mapSSRSReportID
	INNER JOIN mapSSRSServer RS
		ON RC.mapSSRSServerID = RS.mapSSRSServerID
WHERE RC.mapJobID = @intMasterReportJob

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
