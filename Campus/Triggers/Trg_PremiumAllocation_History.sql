Alter Trigger Trg_PremiumAllocation_History on PremiumAllocation for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into PremiumAllocationHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update PremiumAllocation 
set DataChangeDate = getdate()  
from Inserted, PremiumAllocation 
where PremiumAllocation.PremiumAllocationID = Inserted.PremiumAllocationID

END