Create Procedure [dbo].[sp_update_mapJobsFTP_for_OSU] (@intEmployersID As int, @intJobsID As int)

As

Begin

/*
** PRODUCTION DATE:
**
** CREATION DATE:			13-Dec-2010
** AUTHOR: 					Sean Macklin
** PURPOSE: 				To update a record from mapJobsFTP so that Scheduler know which file to pick up 
**							from the FTP server
**
** MODIFICATION HISTORY:
**
*/

Set NoCount On

Declare	@dtFileDate					As SmallDateTime
Declare	@intmapJobsFrequencyTypeID 	As Int

Declare	@cNewDate					As SmallDateTime
Declare	@cNewFullFileName 			As VarChar(50)

Select	Top 1 @dtFileDate = Max(Cast (ScheduledDate As DateTime)),
		@intmapJobsFrequencyTypeID = mapJobsFrequencyTypeID						
From mapJobsQueue
Where mapJobsID = @intJobsID
Group By ScheduledDate, mapJobsFrequencyTypeID
Order By ScheduledDate Desc

Select @cNewDate = 
			Case @intmapJobsFrequencyTypeID
				When 2 Then DateAdd(day, 1, @dtFileDate)
				When 3 Then DateAdd(day, 7, @dtFileDate)
				When 4 Then DateAdd(day, 14, @dtFileDate)
				When 5 Then DateAdd(month, 1, @dtFileDate)
				When 6 Then DateAdd(day, 15, @dtFileDate)
				When 7 Then DateAdd(month, 3, @dtFileDate)
				When 8 Then DateAdd(month, 6, @dtFileDate)
				When 9 Then DateAdd(month, 12, @dtFileDate)
				Else @dtFileDate
			End

Set @cNewFullFileName = 'STD' +
					Right ('0' + Cast(Month (@cNewDate) As VarChar), 2) + 
					Right ('0' + Cast(Day(@cNewDate) As VarChar), 2) +
					Cast(YEAR(@cNewDate) As VarChar) +
					'.txt'

Update mjq
	Set GetFileName = @cNewFullFileName
From mapJobsFTP As mjq
Where	mapJobsID = @intJobsID
	And GetFileName IS NOT NULL
	And Left (GetFileName,3) = 'STD'

End

go
dba.stagetodbo
go
