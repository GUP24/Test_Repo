CREATE PROCEDURE stage.stp_dashboard_AvgResponseTime
	@StartDateTime as datetime, @EndDateTime as datetime
AS

/********************************************************************************
FOR: Returning simple information to the dashboard monitoring system.
	 This returns the average web page response time in a given window.
CAMPUS VERSION: [8.9]
DATE CREATED:	[9/23/2008]
AUTHOR: 	[Leland Von Hollen]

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

select Avg(LoadTime) as OutputData from #temp where DataInsertDate Between @StartDateTime and @EndDateTime

drop table #temp

