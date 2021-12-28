
CREATE PROCEDURE [stage].[stp_dashboard_PctLoadByServer]  
 @ServerName as varchar(30), @StartDateTime as datetime, @EndDateTime as datetime  
AS  
  
/********************************************************************************  
FOR: Returning simple information to the dashboard monitoring system.  
  This returns the percentage of the load based on the number of hits for
	a particular server.  
CAMPUS VERSION: [9.2]  
DATE CREATED: [2/13/2009]  
AUTHOR:  [Leland Von Hollen]  
  
MODIFICATION HISTORY:  
DATE       MODIFIED BY         DESCRIPTION  
________________________________________________________________________________  
  
********************************************************************************/  
  
SET NOCOUNT ON  

declare @TotalHits decimal (12,2)

select *  
into #temp  
from webpageperformance  
where DataInsertDate Between @StartDateTime and @EndDateTime
union
select * from webpageperformancearchive  
where DataInsertDate Between @StartDateTime and @EndDateTime  

select @TotalHits = count(RecordID) from #temp

select case when @TotalHits = 0 then 0 else round(count(recordid)/@TotalHits * 100,1) end 
from #temp 
where webserver = @ServerName

drop table #temp  

