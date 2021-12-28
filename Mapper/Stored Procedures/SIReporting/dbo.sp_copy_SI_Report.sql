create procedure stage.sp_copy_SI_Report
(
	@mapSiReportConfigID int
)

AS

/*************************************************************************
Purpose :	Copy an existing report configuration
Inputs	:	The id of the report to copy
Returns	:	None
Created	:	02/03/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

/*************************************************************************
 Copy Paylist/Paylast report
*************************************************************************/
IF EXISTS(SELECT mapSiReportConfigID FROM mapSiReportConfig WHERE mapSiReportConfigID = @mapSiReportConfigID)
BEGIN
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
		,mapSiReportRecipientID
		,CreateLogonID
		,DataChangeDate
		,AuditLogonID
	)
	SELECT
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
		,mapSiReportRecipientID
		,SUSER_SNAME()
		,GETDATE()
		,SUSER_SNAME()
	FROM mapSiReportConfig
	WHERE mapSiReportConfigID = @mapSiReportConfigID
END
ELSE
BEGIN
	SET @varMessage = 'mapSiReportConfigID ' + CONVERT(varchar, @mapSiReportConfigID) + ' does not exist!'
	RAISERROR(@varMessage, 16, 1)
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
