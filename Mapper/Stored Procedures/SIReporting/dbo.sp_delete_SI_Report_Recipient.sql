CREATE PROCEDURE stage.sp_delete_SI_Report_Recipient
(
	@mapSiReportRecipientID int
)

AS

/*************************************************************************
Purpose :	Deletes a report recipient
Inputs	:	
Returns	:	
Created	:	06/29/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY
/*************************************************************************
 Delete existing reports for user
*************************************************************************/
DELETE
FROM mapSiReportConfig
WHERE mapSiReportRecipientID = @mapSiReportRecipientID
	AND Adhoc = 0

/*************************************************************************
 Delete user 
*************************************************************************/
DELETE
FROM mapSiReportRecipient
WHERE mapSiReportRecipientID = @mapSiReportRecipientID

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
