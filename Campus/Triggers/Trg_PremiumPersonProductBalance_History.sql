Alter Trigger Trg_PremiumPersonProductBalance_History on PremiumPersonProductBalance for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money   

select  @UpdateNumber  = max(dual) + 0.0001 from dual  

insert into PremiumPersonProductBalanceHistory 
	select *,@UpdateNumber, GetDate() 
	from inserted 

update dual set dual = @UpdateNumber   

update PremiumPersonProductBalance 
set DataChangeDate = getdate()  
from Inserted, PremiumPersonProductBalance 
where PremiumPersonProductBalance.PersonsID = Inserted.PersonsID
	AND PremiumPersonProductBalance.ProductsID = Inserted.ProductsID

END