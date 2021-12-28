CREATE PROCEDURE stage.sp_update_SI_Report
(
	@mapSiReportConfigID int,
	@BASReportID int,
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
	@ClaimsOffice varchar(25),
	@mapSiReportRecipientID int
)

AS

/*************************************************************************
Purpose :	Updates report parameters
Inputs	:	Parameters for SI ATP reports
Returns	:
Created	:	02/03/2013
History	:	

Jeremy Gannaway		07/08/2013		QC# 180403
-Modified to lookup policy number from ociReportRequest table

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY
/*************************************************************************
 Get Policy
*************************************************************************/
SET @Policy = NULL

SELECT TOP 1 @Policy = PolicyNumber
FROM ociReportRequest
WHERE ReportID = @BASReportID
	ORDER BY RunDate DESC

/*************************************************************************
 Update SI Parameters in mapSiReportConfig
*************************************************************************/
UPDATE mapSiReportConfig
SET  BASReportID = @BASReportID
	,ReportType = @ReportType
	,ProductType = @ProductType
	,Takeovers = @Takeovers
	,Policy = ISNULL(@Policy, '')
	,SSNDisplay = @SSNDisplay
	,PayGroupFilter = @PayGroupFilter
	,DivisionFilter = @DivisionFilter
	,PegChoiceFilter = @PegChoiceFilter
	,ReportGroupFilter = @ReportGroupFilter
	,ReportLocationFilter = @ReportLocationFilter
	,NoteCodeFilter = @NoteCodeFilter
	,GroupByClaimStatus = @GroupByClaimStatus
	,PaylistReportType = @PaylistReportType
	,ClaimsOffice = @ClaimsOffice
	,mapSiReportRecipientID = @mapSiReportRecipientID
	,DataChangeDate = GETDATE()
	,AuditLogonID = SUSER_SNAME()
WHERE mapSiReportConfigID = @mapSiReportConfigID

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
