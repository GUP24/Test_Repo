CREATE procedure stage.sp_get_EmailToAddresses_Info( @intmapEmployersID as int,  
              @intmapJobsID  as int,  
              @intmapJobsEmailRequestsID as int  
              )  
            
as  
  
BEGIN  
  
/*  
** PRODUCTION DATE:  
**  
** CREATION DATE:   04/19/2002  
** AUTHOR:      Hung Bui  
** PURPOSE:     Retrieve all email addressed information  
**  
** MODIFICATION HISTORY  04/19/2002 Created  
**  
**       03/29/2007 Modified to include only non-success emails  
**          on global email list  
**  
*/  
  
set nocount on  
  
DECLARE @inteeEmailTypesID as int  
  
  
CREATE TABLE #t  
(  
 mapJobsID int,  
 eeEmailTypesID smallint,  
 EmailAddress varchar(100),  
 Active bit,  
 DataChangeDate datetime,  
 AuditLogonID varchar(50),  
)  
  
insert into #t   
select  distinct et.*   
from    mapjobsemailrequests as er  
   inner join mapjobsemailto as et on et.eeemailtypesid = er.eeemailtypesid  
    and et.mapjobsid = er.mapjobsid  
where   er.mapjobsid = @intmapJobsID  
AND  er.mapJobsEmailRequestsID = @intmapJobsEmailRequestsID  
and  er.SentFlag = 0  
and    et.active = 1  
  
SELECT @inteeEmailTypesID = eeEmailTypesID  
FROM mapjobsemailrequests as er  
WHERE er.mapjobsid = @intmapJobsID  
AND  er.mapJobsEmailRequestsID = @intmapJobsEmailRequestsID  
and  er.SentFlag = 0  
  
IF(@inteeEmailTypesID != 1 and @inteeEmailTypesID != 6)  
BEGIN  
  
 INSERT INTO #t   
 select  distinct et.*   
 FROM mapjobsemailto et  
 WHERE mapJobsID = -1  
 AND  Active = 1  
  
END  
  
SELECT *  
FROM #t  
  
  
DROP TABLE #t  
  
END  
  
go
dba.stagetodbo
go
