if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Insert_EventTracker]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Insert_EventTracker]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO


CREATE TRIGGER Trg_Insert_EventTracker ON [EventTracker] 
FOR INSERT
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

-- OK For Campus 4.0 -PK

Declare @RCount int
Declare @EventTrackerID int
Declare @PersonsID int
Declare @EvtID Int
Declare @EvtDate Smalldatetime
Declare @EmployersID Int
Declare @EvtCloseDate SmalldateTime
Declare @AppPRID Int
 
Select @EventTrackerID = EventTrackerID , @PersonsID = PersonsID, @EvtID = eeEventsID, @EvtDate = Eventdate, 
	@EmployersID = EmployersID , @EvtCloseDate = EventCloseDate  from Inserted

Select @RCount = count(*) from EventTracker where PersonsID = @PersonsID and StatusFlag = 1

if @RCount = 0 
	Begin 
		Update EventTracker set StatusFlag = 1 where EventTrackerID = @EventTrackerID and PersonsID = @PersonsID
	End
if @EvtID not in (1,2,31)
	Begin
	Declare cEvtTrk cursor for
		Select AppPersonRecordID  from AppPersonCoverage where PersonsID = @PersonsID  and eeEventID = @EvtID and 
		datediff(day,Eventdate, @EvtDate)  = 0  and EmployersID = @EmployersID and eeApprovalflagID = 2
	Open cEvtTrk
	Fetch Next from cEvtTrk into @AppPRID
	while @@Fetch_Status = 0
		Begin
		Update AppPersonCoverage Set ProofRequireddate = @EvtCloseDate where AppPersonRecordID = @AppPRID
		Fetch Next from cEvtTrk into @AppPRID
		End
	close cEvtTrk
	Deallocate cEvtTrk
	End

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

