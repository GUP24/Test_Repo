CREATE PROCEDURE stage.sp_update_SI_Report_Recipient
(
	@mapSiReportRecipientID int,
	@UserID varchar(50),
	@FirstName varchar(50),
	@LastName varchar(50),
	@EmailAddress varchar(200),
	@PhoneNumber varchar(20)
)

AS

/*************************************************************************
Purpose :	Updates a report recipient
Inputs	:	
Returns	:	
Created	:	02/24/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY
/*************************************************************************
 Insert SI Parameters into mapSiReportConfig
*************************************************************************/
UPDATE mapSiReportRecipient
SET  UserID = @UserID
	,FirstName = @FirstName
	,LastName = @LastName
	,EmailAddress = @EmailAddress
	,PhoneNumber = @PhoneNumber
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
