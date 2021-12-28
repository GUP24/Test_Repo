
CREATE PROCEDURE [stage].[stp_dashboard_AvgResponseTimeByServer]  
 @ServerName as varchar(30), @StartDateTime as datetime, @EndDateTime as datetime  
AS  
  
/********************************************************************************  
FOR: Returning simple information to the dashboard monitoring system.  
  This returns the average load time for a particular server.
CAMPUS VERSION: [9.2]  
DATE CREATED: [2/13/2009]  
AUTHOR:  [Leland Von Hollen]  
  
MODIFICATION HISTORY:  
DATE		MODIFIED BY			DESCRIPTION  
________________________________________________________________________________  
07/31/2009	Leland				Removing eeWebPageID 2000 which is the extract page as we are not looking
									to track the performance of that page with the others
  
********************************************************************************/  
  
SET NOCOUNT ON  

select *  
into #temp  
from webpageperformance  
where DataInsertDate Between @StartDateTime and @EndDateTime and eeWebPageID <> 2000
union  
select * from webpageperformancearchive  
where DataInsertDate Between @StartDateTime and @EndDateTime and eeWebPageID <> 2000

select isnull(avg(LoadTime),0)
from #temp 
where webserver = @ServerName

drop table #temp  