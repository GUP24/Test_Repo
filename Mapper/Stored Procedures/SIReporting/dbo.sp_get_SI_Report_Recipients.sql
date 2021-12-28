CREATE PROCEDURE stage.sp_get_SI_Report_Recipients
(
	@UserID varchar(50),
	@LastName varchar(50),
	@EmailAddress varchar(200),
	@ReportID int
)
AS

/*************************************************************************
Purpose :	Returns SI Report Recipients
Inputs	:	
Returns	:	
Created	:	02/24/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

IF(@ReportID IS NULL)
BEGIN
	SELECT RR.*
	FROM mapSiReportRecipient RR
	WHERE UserID LIKE '%' + ISNULL(@UserID, '') + '%'
		AND LastName LIKE '%' + ISNULL(@LastName, '') + '%'
		AND EmailAddress LIKE '%' + ISNULL(@EmailAddress, '') + '%'
END
ELSE
BEGIN
	SELECT DISTINCT RR.*
	FROM mapSiReportRecipient RR
		INNER JOIN mapSiReportConfig RC
			ON RR.mapSiReportRecipientID = RC.mapSiReportRecipientID
	WHERE RC.BASReportID = @ReportID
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
