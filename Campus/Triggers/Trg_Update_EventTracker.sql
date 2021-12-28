if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Update_EventTracker]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Update_EventTracker]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO


CREATE TRIGGER Trg_Update_EventTracker  ON [EventTracker] 
FOR UPDATE
AS

-- OK for campus 4.0 - PK
-- EventPC table records are deleted when an event is closed.

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsID int
Declare @EventTrackerID int
Declare @RCount int
Declare @NewStatusFlag int
Declare @OldStatusFlag int

Select @PersonsID =PersonsID, @NewStatusFlag = StatusFlag  from Inserted
Select @OldStatusFlag = StatusFlag from deleted

if @NewStatusFlag = 0 and @OldStatusFlag <> 0 
	Begin
		Select @RCount = count(*) from EventTracker where PersonsID = @PersonsID
		If @Rcount > 0
			Begin
				Delete From EventPersonCoverage Where PersonsID = @PersonsID

				Select Top 1 @EventTrackerID = EventTrackerID from EventTracker where
					PersonsID = @PersonsID and StatusFlag = 2 order by EventDate asc
				Update EventTracker Set StatusFlag = 1 where EventTrackerID = @EventTrackerID
			end
	end
			

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

