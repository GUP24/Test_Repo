
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_SetContactAdminEmail]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_SetContactAdminEmail]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_SetContactAdminEmail 
(
	@PersonsID int, 
	@EmployersID int, 
	@PersonEmail varchar(50), 
	@SendToPersonFlag int, 
	@MailText varchar(1000), 
	@PersonPhone varchar(50), 
	@PersonAdminFlag int, 
	@Subject varchar(50),
	@AuditLogonID int, 
	@RetFlag int output
)

AS

/********************************************************************************
FOR:		SetContactAdminEmail
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
07/10/02	Tamara		Added @PersonAdminFlag,@Subject 
08/27/2003	yogesh		added logic for cc mail for Admin ttweb 4883
04/13/2007	Subhash		TD#6941- Email Spoofing not allowed.
********************************************************************************/

Declare @ToEmail varchar(100)
Declare @EmailID varchar(100)
Declare @CCMail varchar(100)
Declare @EmailRequestID int
Declare @PersonName varchar(100)

Set @ToEmail =''
Set @RetFlag = 0

If @PersonAdminFlag = 0 
	Select @PersonName = FirstName + ' ' + LastName from Persons where PersonsID = @PersonsID
Else 
	Select @PersonName = FirstName + ' ' + LastName from Administration where AdministrationID = @PersonsID

Declare cAdmin cursor for
	Select A.Email from administration A, Persons P, EmpLocationAdmin E where A.AdministrationID = e.AdministrationID 
	and E.EmployersLocationID = P.EmployersLocationID and A.eeAdminRoleGroupID = 1 and P.PersonsID = @PersonsID and P.employersID = @EmployersID
Open cAdmin
Fetch next from cAdmin into @EmailID
while @@Fetch_Status = 0
	Begin
	if @ToEmail = ''
		Set  @ToEmail = @EmailID
	else
		Set @ToEmail = @ToEmail + ',' +	@EmailID
	Fetch next from cAdmin into @EmailID
	end
close cAdmin
deallocate cAdmin
if @SendToPersonFlag = 1 
	Set @ccMail = @PersonEmail
else
	Set @ccMail = Null

-- ttweb 4883 fix 8/26/2003 yogesh not required
--if @PersonAdminFlag = 1
	--Set @ccMail = @PersonEmail

--TD# 6941 - Email Spoofing not allowed, so set the From Address
set @PersonEmail = 'EnrollmentSupport@enrollment.com'
	
exec  dbo.stp_email_insert_request 13, @PersonsID, Null, Null, @ToEmail, @ccMail, Null, @AuditLogonID, @EmailRequestID output
if @EmailRequestID > 0 
	Begin
	Insert into EmailCustomMessage (EmailRequestID, PersonName , PersonEmailID, PersonDayTimePhone, PersonText, Subject, PersonAdminFlag, AuditLogonID)
	values (@EmailRequestID, @PersonName , @PersonEmail, @PersonPhone, @MailText, @Subject, @PersonAdminFlag, @AuditLogonID)
	Set @RetFlag = 1
	End


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


