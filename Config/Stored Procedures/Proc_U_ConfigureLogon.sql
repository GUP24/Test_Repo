
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_ConfigureLogon]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_ConfigureLogon]
GO
Create Procedure stp_U_ConfigureLogon
	@UserName varchar(50),
	@NewUserName varchar(50) = "",
	@OldPassword varchar(50),
	@NewPassword varchar(50),
	@AuditLogonID int
	WITH ENCRYPTION
as

/** Test Variable Definition
Declare @UserName varchar(50)
Declare @NewUserName varchar(50)
Declare @OldPassword varchar(50)
Declare @NewPassword varchar(50)
Declare @AuditLogonID int
Declare @ReturnCode int

Set @UserName = "jbond_g"
Set @NewUserName = "jbond"
Set @NewPassword = "bond007"
Set @OldPassword = "goldeneye"
Set @AuditLogonID = 1
End Test Variable Definition **/

Declare @NewUserNameCount int
Declare @LogonID int
Declare @Password varbinary(255)
Declare @FirstLogon tinyint 

Begin

	Set NOCOUNT ON

	If (@NewUserName is NOT NULL) or (@NewUserName != "")
	BEGIN
		Select @NewUserNameCount = count(*) from CNF_Logon Where CNFUserName = @NewUserName
		If @NewUserNameCount > 0 
		BEGIN
			Set @ReturnCode  =3
			GOTO ReturnResult
		END
		Else
		BEGIN
			Select @LogonID = CNFLogonID, @Password = CNFePassword , @FirstLogon = CNFFirstLogon from CNF_Logon Where CNFUserName = @UserName
	
			If (@LogonID = @AuditLogonID) and (pwdcompare(@OldPassword,@Password,0) = 1)
			BEGIN
				If @FirstLogon = 0
					Update CNF_Logon
						Set  CNFePassword = convert(varbinary(255),pwdencrypt(@NewPassword)),
							CNFFirstLogon = 1
					Where CNFLogonID = @LogonID
				Else	
					Update CNF_Logon
						Set  CNFePassword = convert(varbinary(255),pwdencrypt(@NewPassword))
					Where CNFLogonID = @LogonID

				if @@Error !=0 or @@RowCount <=0
				BEGIN
					Set @ReturnCode = 1
					GOTO ReturnResult
				END	
			END
			Else
			BEGIN
				Set @ReturnCode = 2
				GOTO ReturnResult
			END
		END
	END
	Else
	BEGIN
		Select @LogonID = CNFLogonID, @Password = CNFePassword  , @FirstLogon = CNFFirstLogon from CNF_Logon Where CNFUserName = @UserName

		If (@LogonID = @AuditLogonID) and (pwdcompare(@OldPassword,@Password,0) = 1)
		BEGIN
			If @FirstLogon = 0
				Update CNF_Logon
					Set  CNFePassword = convert(varbinary(255),pwdencrypt(@NewPassword)),
						CNFFirstLogon = 1
				Where CNFLogonID = @LogonID
			Else
				Update CNF_Logon
					Set  CNFePassword = convert(varbinary(255),pwdencrypt(@NewPassword))
				Where CNFLogonID = @LogonID

			if @@Error !=0 or @@RowCount <=0
			BEGIN
				Set @ReturnCode = 1
				GOTO ReturnResult
			END	
		END
		Else
		BEGIN
			Set @ReturnCode = 2
			GOTO ReturnResult
		END
	END
		
	Set @ReturnCode = 0		
	ReturnResult:
--	Select @ReturnCode
END


GO

