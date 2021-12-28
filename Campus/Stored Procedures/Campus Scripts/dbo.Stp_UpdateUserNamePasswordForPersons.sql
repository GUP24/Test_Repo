if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_UpdateUserNamePasswordForPersons]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_UpdateUserNamePasswordForPersons]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_UpdateUserNamePasswordForPersons
(
@intPersonsID int,
@intAuditLogonID int,
@strUserName varchar(50),
@strPassword varchar(40),
@RetCode int output
)
-- @RetCode = 	0 -- Insert SuccessFul
--		1 -- User Name Present	
WITH ENCRYPTION
AS

/********************************************************************************
FOR:		[Will Create User Name and Password for Person Added by Campus or Census Load]
CAMPUS VERSION: [4.5]
DATE CREATED:	[07/26/2002]
AUTHOR: 	[Pradeep Kumar]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/
Declare @MaxLogonId int
Declare @eeStatusID int
Declare @FirstLogon int
Set @FirstLogon = 1
Select @eeStatusID = eePersonStatusID from Persons where PersonsID = @intPersonsID 
if @eeStatusID not in (14,4,10,17)
	begin
	Set @FirstLogon = 2
        end

if (Select count(*) from v45_Campus_Inc.dbo.Logon where ltrim(rtrim(UserName)) = ltrim(rtrim(@strUserName))) > 0
	Begin
	Set @RetCode = 1
	return
	End
Else
	Begin
	Select @MaxLogonId = IsNull(Max(LogonID),0) +1 from v45_Campus_Inc.dbo.Logon 
	Insert into V45_Campus_Inc.dbo.Logon (LogonID, UserName, Password, PassLevel, DBConfigId, 
	FirstLogon, LogonType, ePassword, AuditLogonID) Values (@MaxLogonId, @strUserName, @strPassword, 3, 1, 
	@FirstLogon, 1, CONVERT(varbinary(256), pwdencrypt(@strPassword)), @intAuditLogonID)
	Update Persons set UserName = @strUserName , LogonID = @MaxLogonId where PersonsID = @intPersonsID 
	Set @RetCode = 0
	End


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_UpdateUserNamePasswordForPersons]  TO [eeCampus]
GO
