Alter Trigger Trg_AppPersonsLevelCoverage_History on dbo.AppPersonsLevelCoverage 
for Insert,Update 
as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @UpdateNumber money 

select  @UpdateNumber  = max(dual) + 0.0001 from dual 

insert into AppPersonsLevelCoverageHistory 
	select *,@UpdateNumber, GetDate() from inserted 

update dual set dual = @UpdateNumber 

update AppPersonsLevelCoverage 
set DataChangeDate = getdate()  
from Inserted, AppPersonCoverage 
where AppPersonsLevelCoverage.PersonsLevelsCoverageID = Inserted.PersonsLevelsCoverageID

END