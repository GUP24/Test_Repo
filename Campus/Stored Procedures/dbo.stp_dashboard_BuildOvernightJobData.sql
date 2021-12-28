CREATE PROCEDURE [stage].[stp_dashboard_BuildOvernightJobData]
AS

/********************************************************************************
FOR: Adds records to the DashboardData table for use on the WebServer Info Page
CAMPUS VERSION: [9.5]
DATE CREATED:	[4/23/2009]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE		MODIFIED BY		DESCRIPTION
07/31/2009	Leland			Updated E-mails to now pull from the e-mail table instead of the campustask data
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON

declare @StartDateTime as datetime, @EndDateTime as datetime, @ProcessTime decimal (9,2), @RecordsPerSecond as decimal(9,2), @TotalRecords as int

select @startdatetime = floor(cast(getdate() as decimal(18,9))), @EndDateTime = getdate()

declare @temp as table ( NewHireDefaultsRecordsProcessed int
						,NewHireDefaultsRecordsPerSecond decimal(9,2)
						,NextYearDefaultsRecordsProcessed int
						,NextYearDefaultsRecordsPerSecond decimal(9,2)
						,EmailRecordsProcessed int)

--New Hire Default Benefit Allocation - TaskID 1
exec stp_dashboard_GetTaskData @StartDateTime, @EndDateTime, 1, @ProcessTime output, @RecordsPerSecond output, @TotalRecords output

--Have to override the @TotalRecords because it isn't accurately stored by campus task.
select @TotalRecords = count(*) from personcoverage (nolock) where eeelectiontypeid = 12 and datachangedate >= floor(cast(getdate() as money)) and eeeventid = 1
select @TotalRecords = @TotalRecords + count(*) from apppersoncoverage (nolock) where eeelectiontypeid = 12 and datachangedate >= floor(cast(getdate() as money)) and eeeventid = 1
select @TotalRecords = @TotalRecords + count(*) from pendingperscoverage (nolock) where eeelectiontypeid = 12 and datachangedate >= floor(cast(getdate() as money)) and eeeventid = 1

if (@ProcessTime > 0)
	select @RecordsPerSecond = round(@TotalRecords / (@ProcessTime),2)  
else
	select @RecordsPerSecond = 0

insert into @temp (NewHireDefaultsRecordsProcessed,NewHireDefaultsRecordsPerSecond) values(@TotalRecords, @RecordsPerSecond)

--Next Year Defaults and Automatics - TaskID 2

exec stp_dashboard_GetTaskData @StartDateTime, @EndDateTime, 2, @ProcessTime output, @RecordsPerSecond output, @TotalRecords output

update @temp set NextYearDefaultsRecordsProcessed = @TotalRecords, NextYearDefaultsRecordsPerSecond = @RecordsPerSecond

--Everyday Email Process - TaskID5

select @TotalRecords = count(*) from emailrequests (nolock) where senttime > @startdatetime

update @temp set EmailRecordsProcessed = @TotalRecords

--Build the XML and store in DashboardData
declare @xmltemp as xml

set @xmltemp = (select * from @temp for xml AUTO,TYPE)

insert into DashboardData values (1, '', cast(@xmltemp as varchar(8000)), getdate())
