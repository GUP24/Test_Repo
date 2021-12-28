
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Logon_History]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Logon_History]
GO

CREATE Trigger Trg_Logon_History on Logon 
for Insert,Update as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

	if UPDATE(UserName) or UPDATE(PassLevel) or UPDATE(DBConfigID) or UPDATE(FirstLogon) or UPDATE(LogonType) or UPDATE(ClientID) or UPDATE(ClientUserKey)
		insert into LogonHistory select *, getdate() from inserted 

	update Logon set DataChangeDate = Getdate() from inserted, Logon where Logon.LogonID = inserted.LogonID

END