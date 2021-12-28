Alter Trigger Trg_PremiumPayment_History on PremiumPayment for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into PremiumPaymentHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update PremiumPayment 
set DataChangeDate = getdate()  
from Inserted, PremiumPayment 
where PremiumPayment.PremiumPaymentID = Inserted.PremiumPaymentID

END