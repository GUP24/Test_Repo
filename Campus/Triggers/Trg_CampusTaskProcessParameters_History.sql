Alter Trigger Trg_CampusTaskProcessParameters_History on CampusTaskProcessParameters for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into CampusTaskProcessParametersHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update CampusTaskProcessParameters 
set DataChangeDate = getdate()  
from Inserted, CampusTaskProcessParameters 
where CampusTaskProcessParameters.ProcessID = Inserted.ProcessID
	AND CampusTaskProcessParameters.ProcessParameter = Inserted.ProcessParameter

END