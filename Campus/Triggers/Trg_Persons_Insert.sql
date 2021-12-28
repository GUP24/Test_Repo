if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Persons_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Persons_Insert]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO


-- Ok for Campus 4.0 - PK
/*--Modification History -------------------------------------------------------------------------------------
   05/21/2002    sdarisipudi  DB name changed to V45_Campus
   05/30/2002    sdarisipudi  COBRAFlag commented as its been deleted from the table fro V45_Campus
   02/27/2008		BViall		Added Trigger Bypass code (TD #8439)
-----------------------------------------------------------------------------------------------------------------------*/

CREATE TRIGGER [Trg_Persons_Insert] ON dbo.Persons 
FOR INSERT
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @FirstName varchar(50),
	@LastName varchar(50),
	@UserName varchar(50),
	@OldUserName varchar(50),
	@NewUserName varchar(50),
        @NewPassword varchar(50),
	@PersonsId integer, 
	@LogonId integer, 
	@TerminationDate smalldatetime, 
	@DeathDate smalldatetime, 
        @eePersonStatusId integer, 
	@Email varchar(50), 
	@EmployersLocationId integer, 
	@SSN char(12),
	@AuditLogonId integer,
       	@MaxLogonId integer, 
       	@EmailTestFlag integer,
       	@EmailDestination varchar(100),
       	@rnd varchar(20), 
       	@ssn2 char(2),
       	@rnd2 char(2),
       	@EmailRequestID int,
       	@emailtext varchar(4000),
       	@eeClassID int,
       	@HireDate smalldatetime,
	@UniqueKey varchar(8),
	@EmployersID int,
	@trycount integer

--Select 'Insert'
set TEXTSIZE 64000
SET CURSOR_CLOSE_ON_COMMIT  ON 

-- select 'Person Inserted'
-- NOTE:  We assume that only one insert will happen at a time. The business logic is responsible for
--   ensuring this.
Select @PersonsId=PersonsId, @LogonId=LogonId, @TerminationDate=TerminationDate, @DeathDate=DeathDate, 
       	@eePersonStatusId = eePersonStatusID, @UserName=UserName, @Email=Email, 
	@FirstName=FirstName, @LastName=LastName, @EmployersLocationId=EmployersLocationId, @SSN=SSN,
	@AuditLogonId=AuditLogonId, @eeClassID=eeClassID, @HireDate=HireDate, @EmployersID = EmployersID
	From INSERTED


if not exists(select userPasswordID from employerUserPassword where employersID=@employersID and userPasswordFlag=0) OR (select userPasswordID from employerUserPassword where employersID=@employersID and userPasswordFlag=0) != 4
	exec dbo.Stp_CreateUserNamePasswordForPersons @PersonsId

-- send email
if (@TerminationDate is null) and (@DeathDate is null)
	begin -- If Person Status Can receive email or not
	Select @eePersonStatusId, @EmployersID
	if (Select count(*) from EmployerPersonStatus where eePersonStatusID = @eePersonStatusId AND EmployersID = @EmployersID and ReceiveEmailFlag = 1) > 0
		Begin
		--Select '1'
		if (@eeClassID > 0) and ( datediff(day, getdate(), dateadd(day, 30, @HireDate) ) < 0 )
			Begin
			exec stp_email_insert_request 10, @PersonsID, null, null, null, null, null, @AuditLogonID, @EmailRequestID output
			--Select '2'
			End
		else
			Begin
			--Select '3'
			If (Select count(*) from classesoptions where eeClassID = @eeClassID and Employersid = @EmployersID) > 0
				Begin
				--Select '4'
				exec stp_email_insert_request 1, @PersonsID, null, null, null, null, null, @AuditLogonID, @EmailRequestID output
				End
			Else
				Begin
				--Select '5'
				exec stp_email_insert_request 17, @PersonsID, null, null, null, null, null, @AuditLogonID, @EmailRequestID output
				End
			End
		end
	End

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

