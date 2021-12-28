if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Logon_Trg_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Logon_Trg_Insert]
GO

-- Ok for Campus 4.0 - PK
/*--Modification History-------------------------------------------------------------------------------------------
   05/21/2002    sdarisipudi  DB name changed to V45_Campus
   02/27/2008	 BViall	      Added Trigger Bypass code
-----------------------------------------------------------------------------------------------------------------------------*/

CREATE TRIGGER Logon_Trg_Insert ON dbo.Logon 
FOR INSERT 

AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

UPDATE	Logon 
SET		Logon.FirstLogon = 1
FROM	Logon
		INNER JOIN inserted ON Logon.LogonID = inserted.LogonID

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

