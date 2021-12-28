ALTER Trigger Trg_CampusTaskServer_History on CampusTaskServer for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into CampusTaskServerHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update CampusTaskServer 
set DataChangeDate = getdate()  
from Inserted, CampusTaskServer 
where CampusTaskServer.Environment = Inserted.Environment

END