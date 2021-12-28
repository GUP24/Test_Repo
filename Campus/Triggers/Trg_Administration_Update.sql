if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_Administration_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_Administration_Update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

--OK for Campus 4.0 - PK
/*--Modification History-------------------------------------------------------------------------------------------
   05/21/2002    sdarisipudi  DB name changed to V45_Campus
   02/27/2008	 BViall		  Added Trigger Bypass code (TD #8439)
-----------------------------------------------------------------------------------------------------------------------------*/

CREATE TRIGGER trg_Administration_Update ON dbo.Administration 
FOR UPDATE
AS
 
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @TerminationDate smalldatetime
Declare @TerminationDate_old smalldatetime
Declare @DB_Inc varchar(20)
Declare @UpdateSQL varchar(1000)
Declare @LogonID  int
Declare @AuditLogonID  int

Select @LogonID = LogonID , @AuditLogonID = AuditLogonID from Inserted

select @TerminationDate_old=TerminationDate from deleted
select @TerminationDate = TerminationDate from inserted

Select @DB_Inc = IncCampusDatabaseName from eeDatabaseName
--Select '2'

--if (@TerminationDate_old is null) and (@TerminationDate is not null)
if  (@TerminationDate is not null) and (datediff(dd, @TerminationDate,  getdate()) > = 0)
	begin
	Set @UpdateSQL = 'update ' + ltrim(@DB_Inc) + '.dbo.Logon set FirstLogon = 2 , AuditLogonID = ' + ltrim(@AuditLogonID) + '  where ' + ltrim(@DB_Inc) + '.dbo.Logon.LogonID = ' + ltrim(@LogonID) -- Cann't log into system

--	update V45_Campus_Inc.dbo.Logon set FirstLogon = 2 , AuditLogonID = Inserted.AuditLogonID
--             from Inserted 
--             where V45_Campus_Inc.dbo.Logon.LogonID = Inserted.LogonID -- Cann't log into system
             end
else if (@TerminationDate_old is not null) and (@TerminationDate is null)
--else if (@TerminationDate is null)
	begin    -- activate the Admin
	Set @UpdateSQL = 'update ' + ltrim(@DB_Inc) + '.dbo.Logon set FirstLogon = 1 , AuditLogonID = ' + ltrim(@AuditLogonID) + '  where ' + ltrim(@DB_Inc) + '.dbo.Logon.LogonID = ' + ltrim(@LogonID) -- Cann't log into system

--             update V45_Campus_Inc.dbo.Logon set FirstLogon = 1,
--             PassLevel = 5 , AuditLogonID = Inserted.AuditLogonID from Inserted
--             where V45_Campus_Inc.dbo.Logon.LogonID = Inserted.LogonID    -- can log into the system & be admin
	end
Exec (@UpdateSQL)

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
