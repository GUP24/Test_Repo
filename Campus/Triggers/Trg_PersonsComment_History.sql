Alter Trigger Trg_PersonsComment_History on PersonsComment for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into PersonsCommentHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update PersonsComment 
set DataChangeDate = getdate()  
from Inserted, PersonsComment 
where PersonsComment.PersonsCommentID = Inserted.PersonsCommentID

END