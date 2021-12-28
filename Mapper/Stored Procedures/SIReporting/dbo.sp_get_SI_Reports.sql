CREATE PROCEDURE stage.sp_get_SI_Reports
(
	@UserID varchar(50),
	@LastName varchar(50),
	@EmailAddress varchar(200),
	@ReportID int
)

AS

/*************************************************************************
Purpose :	Returns SI Reports
Inputs	:	
Returns	:	None
Created	:	02/03/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

IF (@ReportID IS NULL)
BEGIN
	SELECT 
		 mapSiReportConfigID
		,RR.mapSiReportRecipientID
		,RR.UserID
		,RR.FirstName
		,RR.LastName
		,RR.EmailAddress
		,RR.PhoneNumber		
		,ISNULL(BASReportID, '') as BASReportID
		,ISNULL(ReportType, '') as ReportType
		,ISNULL(ProductType, '') as ProductType
		,ISNULL(Takeovers, '') as Takeovers
		,ISNULL(Policy, '') as Policy
		,ISNULL(SSNDisplay, '') as SSNDisplay
		,ISNULL(PayGroupFilter, '') as PayGroupFilter
		,ISNULL(DivisionFilter, '') as DivisionFilter
		,ISNULL(PegChoiceFilter, '') as PegChoiceFilter
		,ISNULL(ReportGroupFilter, '') as ReportGroupFilter
		,ISNULL(ReportLocationFilter, '') as ReportLocationFilter
		,ISNULL(NoteCodeFilter, '') as NoteCodeFilter
		,ISNULL(GroupByClaimStatus, '') as GroupByClaimStatus
		,ISNULL(PaylistReportType, '') as PaylistReportType
		,ISNULL(ClaimsOffice, '') as ClaimsOffice
	FROM mapSiReportRecipient RR
		LEFT JOIN mapSiReportConfig R
			ON R.mapSiReportRecipientID = RR.mapSiReportRecipientID			
	WHERE ISNULL(Adhoc, 0) = 0
		AND (UserID = @UserID or @UserID IS NULL)
		AND ISNULL(LastName, '') LIKE '%' + ISNULL(@LastName, '') + '%'
		AND ISNULL(EmailAddress, '') LIKE '%' + ISNULL(@EmailAddress, '') + '%'
	ORDER BY UserID
END
ELSE
BEGIN
	SELECT 
		 mapSiReportConfigID
		,RR.mapSiReportRecipientID
		,RR.UserID
		,RR.FirstName
		,RR.LastName
		,RR.EmailAddress
		,RR.PhoneNumber
		,BASReportID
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
	FROM mapSiReportConfig R
		INNER JOIN mapSiReportRecipient RR
			ON R.mapSiReportRecipientID = RR.mapSiReportRecipientID
	WHERE Adhoc = 0
		AND BASReportID = @ReportID
	ORDER BY UserID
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
