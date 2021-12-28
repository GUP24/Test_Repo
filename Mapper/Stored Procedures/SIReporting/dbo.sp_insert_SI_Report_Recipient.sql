CREATE PROCEDURE stage.sp_insert_SI_Report_Recipient
(
	@UserID varchar(50),
	@FirstName varchar(50),
	@LastName varchar(50),
	@EmailAddress varchar(200),
	@PhoneNumber varchar(20),
	@InsertedUserID varchar(50) output
)

AS

/*************************************************************************
Purpose :	Inserts a report recipient
Inputs	:	
Returns	:	
Created	:	02/24/2013
History	:	Jeremy Gannaway			08/25/2013
			-Added code to remove non-alpha characters

*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varTmpUserID	varchar(50) = @UserID
DECLARE @intCount		int = 1
DECLARE @NonAlpha		VARCHAR(50) = '%[^a-z]%'

BEGIN TRY
/*************************************************************************
 Insert SI Parameters into mapSiReportConfig
*************************************************************************/

--Remove non alpha characters
WHILE PATINDEX(@NonAlpha, @UserID) > 0
BEGIN
	SET @UserID = STUFF(@UserID, PATINDEX(@NonAlpha, @UserID), 1, '')
END

--If UserID already exists add number to end of UserID
WHILE EXISTS(SELECT 1 FROM mapSiReportRecipient WHERE UserID = @UserID)
BEGIN
	SET @UserID = @varTmpUserID + CONVERT(varchar, @intCount)
	SET @intCount = @intCount + 1	
END

INSERT INTO mapSiReportRecipient
(
	 UserID
	,FirstName
	,LastName
	,EmailAddress
	,PhoneNumber
)
SELECT
	 @UserID
	,@FirstName
	,@LastName
	,@EmailAddress
	,@PhoneNumber

SET @InsertedUserID = @UserID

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
