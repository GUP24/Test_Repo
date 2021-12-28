if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Employers_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Employers_Update]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_Employers_Update ON [dbo].[Employers] 
FOR UPDATE
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @EmployersID int, @OldFutureEventsFlag tinyint, @NewFutureEventsFlag tinyint, @AuditLogonID int

select @OldFutureEventsFlag = FutureEventsFlag from deleted
select @EmployersID = EmployersID, @NewFutureEventsFlag = FutureEventsFlag, @AuditLogonID = AuditLogonID from inserted

If update(FutureEventsFlag)
	begin
		If (@OldFutureEventsFlag > 0 and @NewFutureEventsFlag = 0)
			begin
				Update EmployersEvents
				set NumberOfDaysInFuture = 0,
				AuditLogonID = @AuditLogonID
				Where EmployersID = @EmployersID
					and NumberOfDaysInFuture > 0
			end
		
	end
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

