ALTER Trigger Trg_CampusTaskProcess_History on CampusTaskProcess for Insert,Update 

as 

If NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into CampusTaskProcessHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update CampusTaskProcess 
set DataChangeDate = getdate()  
from Inserted, CampusTaskProcess 
where CampusTaskProcess.ProcessID = Inserted.ProcessID

END