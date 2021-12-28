CREATE PROCEDURE [stage].[stp_dashboard_BuildWebServerPageData]    
AS    
    
/********************************************************************************    
FOR: Adds records to the DashboardData table for use on the WebServer Info Page
CAMPUS VERSION: [9.5]    
DATE CREATED: [4/23/2009]    
AUTHOR:  [Leland Von Hollen]    
    
MODIFICATION HISTORY:    
DATE		MODIFIED BY		DESCRIPTION
________________________________________________________________________________    
07/01/2009	LVH				Modified to remove page ID 2000 from the list since this is
							for data extraction and is abnormally long.   

07/31/2009	LVH				Modified Server Load KPI down to 10/5 and disconnected server load from overall.
    
********************************************************************************/    
    
SET NOCOUNT ON    


declare  @TotalRecordCount as decimal (9,2)
		,@MinutesToShow as decimal (12,6)
		,@LoadTimeKPIYellow as decimal (5,2)
		,@LoadTimeKPIRed as decimal (5,2)
		,@PercentLoadLowKPIYellow as decimal (5,2)
		,@PercentLoadLowKPIRed as decimal (5,2)
		,@PercentLoadHiKPIYellow as decimal (5,2)
		,@PercentLoadHiKPIRed as decimal (5,2)
		,@PercentLoadKPIMinRequired as int
		,@PagesPerIcon as decimal (5,2)
		,@IconSpeedIncrement as decimal (5,2)
		,@IconSpeedMin as int
		,@IconSpeedMax as int

declare @temp as table
		(ID int identity(1,1)
		,WebServer varchar(30)
		,RecordCount int
		,AverageLoadTime decimal(8,2)
		,PercentLoad decimal (5,2)
		,IconCount int
		,IconSpeed int
		,LoadTimeKPI tinyint
		,PercentLoadKPI tinyint
		,ServerKPI tinyint
		)

--Set the KPI Threshold Values and other constants	
select	 @MinutesToShow = 15
		,@LoadTimeKPIYellow = 1
		,@LoadTimeKPIRed = 1.5
		,@PercentLoadLowKPIYellow = 10
		,@PercentLoadLowKPIRed = 5
		,@PercentLoadHiKPIYellow = 50
		,@PercentLoadHiKPIRed = 60
		,@PercentLoadKPIMinRequired = 250
		,@PagesPerIcon = 100
		,@IconSpeedIncrement = .15
		,@IconSpeedMin = 5
		,@IconSpeedMax = 14

--Get the base data
insert into @temp (WebServer, RecordCount, AverageLoadTime)
select webserver, count(*), round(avg(loadtime),2)
from webpageperformance (nolock)
where DataInsertDate Between GetDate()-(@MinutesToShow/1440) and GetDate()
	and eewebpageid <> 2000
group by webserver

--Get the total record count to use for getting the Precent Load by Server
select @TotalRecordCount = sum(RecordCount) from @temp

--Add in Percent Load
update @temp 
set	 PercentLoad = round(100 * RecordCount/@TotalRecordCount,1)
	
--Add In Icon and Individual KPI
update @temp 
set  IconCount = Case	When (ceiling(RecordCount/@PagesPerIcon)>16) Then 16 
						Else ceiling(RecordCount/@PagesPerIcon) End
	,IconSpeed = Case	When (abs((AverageLoadTime / @IconSpeedIncrement) - (@IconSpeedMax + 1)) > @IconSpeedMax)	Then @IconSpeedMax
						When (abs((AverageLoadTime / @IconSpeedIncrement) - (@IconSpeedMax + 1)) < @IconSpeedMin)	Then @IconSpeedMin
						Else abs((AverageLoadTime / @IconSpeedIncrement) - (@IconSpeedMax + 1)) End
	,LoadTimeKPI = Case When (AverageLoadTime > @LoadTimeKPIRed) Then 2
						When (AverageLoadTime > @LoadTimeKPIYellow) Then 1
						Else 0 End
	,PercentLoadKPI = Case	When @TotalRecordCount < @PercentLoadKPIMinRequired Then 0
							When (PercentLoad < @PercentLoadLowKPIRed or PercentLoad > @PercentLoadHiKPIRed) Then 2
							When (PercentLoad < @PercentLoadLowKPIYellow or PercentLoad > @PercentLoadHiKPIYellow) Then 1
							Else 0 End

--Add Composite KPI
update @temp

set ServerKPI = LoadTimeKPI

--LVH Code for having ServerKPI Tied to the greater of the LoadTimeKPI/PercentLoadKPI
--set ServerKPI = case	When (LoadTimeKPI > PercentLoadKPI) Then LoadTimeKPI
						--Else PercentLoadKPI End


declare @x int, @y int
select @x = 1, @y = count(*) from @temp

--Loop through each server and build the xml output to DashboardData
while @x <= @y
begin

	declare @xmltemp as xml, @WebServer varchar(30)
	select @WebServer = WebServer from @temp where id = @x	

	set @xmltemp = (select WebServer
						,RecordCount
						,AverageLoadTime
						,PercentLoad
						,IconCount
						,IconSpeed
						,(case	When LoadTimeKPI = 0 then 'Green'
								When LoadTimeKPI = 1 then 'Yellow'
								When LoadTimeKPI = 2 then 'Red' end) "LoadTimeKPI_Color"	
						,(case	When PercentLoadKPI = 0 then 'Green'
								When PercentLoadKPI = 1 then 'Yellow'
								When PercentLoadKPI = 2 then 'Red' end) "PercentLoadKPI_Color"				
						,(case	When ServerKPI = 0 then 'Green'
								When ServerKPI = 1 then 'Yellow'
								When ServerKPI = 2 then 'Red' end) "ServerKPI_Color"				
				from @temp
				where id = @x
				for xml AUTO,TYPE)

	insert into DashboardData values (0, @WebServer, cast(@xmltemp as varchar(8000)), getdate())

	set @x = @x + 1
end


