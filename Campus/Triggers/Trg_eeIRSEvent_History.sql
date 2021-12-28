GO
if exists (select * from sysobjects where id = object_id(N'[Trg_eeIRSEvent_History]') and 
	OBJECTPROPERTY(id, N'IsTrigger') = 1) drop trigger [Trg_eeIRSEvent_History]
GO
Create Trigger Trg_eeIRSEvent_History 
on eeIRSEvent 
for Insert,Update 
as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   
select  @UpdateNumber  = max(dual) + 0.0001 from dual  
insert into eeIRSEventHistory select *,@UpdateNumber,GETDATE() from inserted  
Update eeIRSEventHistory set DataChangeDate=getdate() where UpdateNumber = @UpdateNumber 
update dual set dual = @UpdateNumber   
update eeIRSEvent set DataChangeDate = getdate()  
from Inserted, eeIRSEvent where eeIRSEvent.eeIRSEventID = Inserted.eeIRSEventID

END