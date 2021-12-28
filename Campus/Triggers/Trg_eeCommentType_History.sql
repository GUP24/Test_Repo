Alter Trigger Trg_eeCommentType_History on eeCommentType for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into eeCommentTypeHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update eeCommentType 
set DataChangeDate = getdate()  
from Inserted, eeCommentType 
where eeCommentType.eeCommentTypeID = Inserted.eeCommentTypeID

END