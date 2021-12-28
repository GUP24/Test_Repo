if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_CreateUserNamePasswordForPersons]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_CreateUserNamePasswordForPersons]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Will Create User Name and Password for Person Added by Campus or Census Load
CAMPUS VERSION: 4.5
DATE CREATED:	07/26/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
---------------------------------------------------------------------------------------------
3/31/2004	Subhash		Permissions and Encryption removed
9/29/2004	C.Knight	TD #1742 - Stored Procedure getting in an infinate loop when the UserName or Password
				can't be created.  Also removed unnecessary cursor
********************************************************************************/

CREATE PROCEDURE dbo.Stp_CreateUserNamePasswordForPersons
( @PersonsID int)

AS

Declare @CensusLoadFlag int
Declare @DefaultUserFlag int
Declare @intEmployersID int
Declare @intAuditLogonID int
Declare @strUserName varchar(50)
Declare @strPassword varchar(40)
Declare @RetCode int
Declare @TryCount int
Declare @UserPwdID int

Select 	@intEmployersID = Persons.EmployersID, 
	@intAuditLogonID = Persons.AuditLogonID, 
	@DefaultUserFlag = Employers.DefaultUserPwdFlag 
From Persons INNER JOIN Employers ON Persons.EmployersID = Employers.EmployersID 
Where PersonsID = @PersonsID and CensusLoadUserFlag = 0

If @intEmployersID > 0
	Begin
		Select @PersonsID
		--Select @CensusLoadFlag = CensusLoadUserFlag , @DefaultUserFlag = DefaultUserPwdFlag from Employers where EmployersID = @intEmployersID
		--if @CensusLoadFlag = 0 
			--Begin
			Set @TryCount = 1
			If @DefaultUserFlag = 0 -- Default User name and Password
				Begin
					-- For UserName
					Select @UserPwdID = eeUserPasswordID from eeUserPassword where DefaultRuleFlag = 0 and UserPasswordFlag = 0
					exec dbo.Stp_GenerateUserNamePassword @intEmployersID , @PersonsID , @UserPwdID, @strUserName output
					-- ForPassword
					Select @UserPwdID = eeUserPasswordID from eeUserPassword where DefaultRuleFlag = 0 and UserPasswordFlag = 1
					exec dbo.Stp_GenerateUserNamePassword @intEmployersID , @PersonsID , @UserPwdID, @strPassword output
				End
			Else -- Take Defined User Name and Password
				Begin
					-- For UserName
					Select @UserPwdID = UserPasswordID from EmployerUserPassword where EmployersID = @intEmployersID and UserPasswordFlag = 0
					exec dbo.Stp_GenerateUserNamePassword @intEmployersID , @PersonsID , @UserPwdID, @strUserName output
					-- ForPassword
					Select @UserPwdID = UserPasswordID from EmployerUserPassword where EmployersID = @intEmployersID and UserPasswordFlag = 1
					exec dbo.Stp_GenerateUserNamePassword @intEmployersID , @PersonsID , @UserPwdID, @strPassword output
				End
	
			IF ((@strUserName IS NULL) OR (len(@strUserName)=0) OR (@strPassword IS NULL) OR (len(@strPassword)=0))
				BEGIN
					IF @@TRANCOUNT > 0
						ROLLBACK TRANSACTION
					RAISERROR('The UserName or Password returned empty or null',16,1)
					GOTO EndResult
				END
	
			While @TryCount >=0
				Begin
					Select @strUserName, @strPassword
					exec dbo.Stp_UpdateUserNamePasswordForPersons @PersonsID, @intAuditLogonID, @strUserName, @strPassword, @RetCode output
					If @RetCode = 1 
						Begin
							Set @strUserName = rtrim(ltrim(@strUserName)) +  CONVERT(varchar, @trycount)
							Set @TryCount = @TryCount + 1
						End
					Else
						Begin
							Set @TryCount = -1
						End
				End
	End

EndResult:
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


