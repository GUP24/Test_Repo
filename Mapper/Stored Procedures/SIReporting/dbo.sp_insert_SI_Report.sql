CREATE PROCEDURE stage.sp_insert_SI_Report
(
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
	@mapSiReportRecipientID int,
	@Adhoc bit = 0,
	@mapSiReportConfigID int = NULL output
)

AS

/*************************************************************************
Purpose :	Inserts report parameters for recurring reports
Inputs	:	Parameters for SI reports
Returns	:	The mapSiReportConfigID of the inserted report config
Created	:	02/03/2013
History	:	

Jeremy Gannaway		07/08/2013		QC# 179856
-Modified to lookup policy number from ociReportRequest table

Jeremy Gannaway		08/03/2013		QC# 180403
-Added order by clause to get policy query

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)
DECLARE @tmp		TABLE (ID INT)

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
 Insert SI Parameters into mapSiReportConfig
*************************************************************************/
INSERT INTO mapSiReportConfig
(
	 BASReportID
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
	,ClaimsOffice
	,mapSiReportRecipientID
	,Adhoc
	,CreateLogonID
	,DataChangeDate
	,AuditLogonID
)
OUTPUT Inserted.mapSiReportConfigID INTO @tmp
SELECT
	 @BASReportID
	,@ReportType
	,@ProductType
	,@Takeovers
	,ISNULL(@Policy, '')
	,@SSNDisplay
	,@PayGroupFilter
	,@DivisionFilter
	,@PegChoiceFilter
	,@ReportGroupFilter
	,@ReportLocationFilter
	,@NoteCodeFilter
	,@GroupByClaimStatus
	,@PaylistReportType
	,@ClaimsOffice
	,@mapSiReportRecipientID
	,@Adhoc
	,SUSER_SNAME()
	,GETDATE()
	,SUSER_SNAME()

SELECT TOP 1 @mapSiReportConfigID = ID
FROM @tmp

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
