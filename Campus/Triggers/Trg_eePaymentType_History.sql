Alter Trigger Trg_eePaymentType_History on eePaymentType for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into eePaymentTypeHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update eePaymentType 
set DataChangeDate = getdate()  
from Inserted, eePaymentType 
where eePaymentType.eePaymentTypeID = Inserted.eePaymentTypeID

END