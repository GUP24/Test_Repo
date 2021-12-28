if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Logon_Trg_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Logon_Trg_Update]
GO

SET QUOTED_IDENTIFIER OFF
GO
SET ANSI_NULLS ON 
GO

-- NOTE: Keep the SET QUOTED_IDENTIFIER to 'OFF' after generating the SQL script from the table.

--OK for campus 4.0 - PK
/*--Modification History-------------------------------------------------------------------------------------------
   05/21/2002    sdarisipudi  DB name changed to V45_Campus
   09/22/2003    kbeke    Removed if update(firstlogon) statement ... we want to process pw encryption logic whether
                          or not FirstLogon is updated. 
   09/22/2003	 sdarisipudi	changed the quoted_identifier to 'OFF'
   02/27/2008	 BViall			Added Trigger Bypass code (TD #8439)
-----------------------------------------------------------------------------------------------------------------------------*/

CREATE TRIGGER Logon_Trg_Update ON dbo.Logon 
FOR UPDATE

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

SET NOCOUNT ON

Declare @InsertedLogonID int
Declare @DB varchar(20)
Declare @SQL varchar(300)
Declare @SQL1 nvarchar(300)
Declare @paramdef nvarchar(100)
Declare @UpdSQL varchar(1000)
Declare @NCount int
Declare @UserName_upd  varchar(50)
Declare @AuditLogonID_Upd int


if update ( username )
	Begin
		Select @DB = CampusDatabaseName from eeDatabaseName
		Select @InsertedLogonID = LogonID  from inserted
		Set @SQL =  'select @NCount = Count(*) from ' + ltrim(@DB) + '.dbo.Administration where LogonID = ' + ltrim(@InsertedLogonID)
		Set @SQL1 = N''+ltrim(@SQL)+''
		Set @paramdef = N' @NCount int OutPut'

		Exec sp_executesql @SQL1, @paramdef, @NCount Output

		if (@NCount > 0)
			Begin
				Select @UserName_upd = UserName , @AuditLogonID_Upd = AuditLogonID from Logon where LogonID = @InsertedLogonID
    			Set @UpdSQL =  'update ' + ltrim(@DB) + '.dbo.Administration   Set UserName = "' + ltrim(@UserName_upd) + '" ,
								AuditLogonID = ' + ltrim(@AuditLogonID_Upd)  +	' where LogonID = ' + ltrim(@InsertedLogonID)

				exec (@UpdSQL)
			End
		Else
			Begin
				Select @UserName_upd = UserName , @AuditLogonID_Upd = AuditLogonID from Logon where LogonID = @InsertedLogonID
    			Set @UpdSQL =  'update ' + ltrim(@DB) + '.dbo.Persons   Set UserName = "' + ltrim(@UserName_upd) + '"  , 
								AuditLogonID = ' + ltrim(@AuditLogonID_Upd)  + ' where LogonID = ' + ltrim(@InsertedLogonID)

				exec (@UpdSQL)
   			End
	End
	
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

