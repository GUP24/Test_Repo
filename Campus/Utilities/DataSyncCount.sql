-- ChangeFlag = S (data to by Synced - unprocessed data)
SET NOCOUNT ON

select count(*) as Persons50, changeflag
from persons50
group by changeflag

select count(*) as PersonAdditionalInfo50, changeflag
from PersonAdditionalInfo50
group by changeflag

select count(*) as PersonInfoValue50, changeflag
from PersonInfoValue50
group by changeflag

select count(*) as PersonOrgDateValue50, changeflag
from PersonOrgDateValue50
group by changeflag

select count(*) as PersonOrgValue50, changeflag
from PersonOrgValue50
group by changeflag

select count(*) as PersonSalaryIllustration50, changeflag
from PersonSalaryIllustration50
group by changeflag

select count(*) as PersonSalaryValue50, changeflag
from PersonSalaryValue50
group by changeflag

SET NOCOUNT OFF
