Alter Trigger Trg_PremiumPaymentProcessed_History on PremiumPaymentProcessed for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into PremiumPaymentProcessedHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update PremiumPaymentProcessed 
set DataChangeDate = getdate()  
from Inserted, PremiumPaymentProcessed 
where PremiumPaymentProcessed.PremiumPaymentID = Inserted.PremiumPaymentID

END