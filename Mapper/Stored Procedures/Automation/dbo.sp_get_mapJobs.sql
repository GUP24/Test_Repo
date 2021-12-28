CREATE procedure STAGE.sp_get_mapJobs	@mapJobsID int = -1,
						@mapEmployersID int = -1,
						@ActiveJob	int = -1,
						@LimitResults	bit = 0

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		03/15/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get jobs.  Depending on value of @mapEmployersID and @ActiveJob.
**
** MODIFICATION HISTORY:	
** Carlis Knight 7/28/2008 Removed extra set for SQL 2005
*/
Declare @sql nvarchar(2000)
Declare @where nvarchar(500)


--Set @sql = 'SELECT * FROM mapJobs mj INNER JOIN mapEmployers me ON mj.mapEmployersID = me.mapEmployersID INNER JOIN mapJobsPrefs mjp on mj.mapJobsID = mjp.mapJobsID '
Set @sql = '
	SELECT * FROM mapJobs mj 
	INNER JOIN mapEmployers me 
		ON mj.mapEmployersID = me.mapEmployersID 
	INNER JOIN mapJobsPrefs mjp 
		on mj.mapJobsID = mjp.mapJobsID 
	LEFT OUTER JOIN mapJobsFTP ftp
		on mj.mapJobsID = ftp.mapJobsID
		and ftp.GetFileName is not null'


If @LimitResults = 1
	Set @where = ' where ((mj.JobName like ''%BAFF%'' and mj.direction=''OUT'') or (mj.direction=''IN''))'

If @mapEmployersID <> -1
	Begin
		if @where <> ''
			Set @where = @where + ' and me.mapEmployersID=' + Cast(@mapEmployersID as nvarchar)
		else
			Set @where = ' where me.mapEmployersID=' + Cast(@mapEmployersID as nvarchar)
	End
If @ActiveJob <> -1
	Begin
		if @where <> ''
			Set @where = @where + ' and ActiveJob=' + Cast(@ActiveJob as nvarchar)
		else
			Set @where = ' where ActiveJob=' + Cast(@ActiveJob as nvarchar)
	End
If @mapJobsID <> -1
	Begin
		if @where <> ''
			Set @where = @where + ' and mj.mapJobsID=' + Cast(@mapJobsID as nvarchar)
		else
			Set @where = ' where mj.mapJobsID=' + Cast(@mapJobsID as nvarchar)
	End

Set @sql = @sql + @where + ' ORDER BY me.EmployerName, mj.JobName'
print @sql
exec sp_executesql @sql

END
GO

