Alter Trigger Trg_CampusTask_History on CampusTask for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into CampusTaskHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update CampusTask 
set DataChangeDate = getdate()  
from Inserted, CampusTask 
where CampusTask.TaskID = Inserted.TaskID

END