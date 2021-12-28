Alter Trigger Trg_PremiumProcessingSchedule_History on PremiumProcessingSchedule for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into PremiumProcessingScheduleHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update PremiumProcessingSchedule 
set DataChangeDate = getdate()  
from Inserted, PremiumProcessingSchedule 
where PremiumProcessingSchedule.EmployersID = Inserted.EmployersID
	AND PremiumProcessingSchedule.ProcessDate = Inserted.ProcessDate
	
END