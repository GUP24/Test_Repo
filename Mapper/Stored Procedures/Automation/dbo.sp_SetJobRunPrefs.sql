SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON
GO

/****** Object:  Stored Procedure dbo.sp_SetJobRunPrefs   Script Date: 2002-04-21 8:26:28 PM ******/
if exists (select * from sysobjects where id = object_id(N'[eeMapper].[sp_SetJobRunPrefs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [eeMapper].[sp_SetJobRunPrefs]
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_SetJobRunPrefs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_SetJobRunPrefs]
GO

CREATE procedure [dbo].sp_SetJobRunPrefs	(
					@mapJobsID 		int,
					@mapJobsQueueID		int
					)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/1/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Set the Next Year mode.
**
** MODIFICATION HISTORY:	
					Richard W Collins
						Added Email Type 5 for internal job failures
*/

Declare @Direction varchar(8)

-- Update the NextYearMode and TestMode flags
update	mjp
set	mjp.NextYearMode=mjrp.NextYearMode,
	mjp.TestMode=mjrp.TestMode
from	mapJobsPrefs mjp inner join mapJobsRunPrefs mjrp on mjp.mapJobsID = mjrp.mapJobsID
where	mjp.mapJobsID=@mapJobsID
and	mjrp.mapJobsQueueID = @mapJobsQueueID


-- Update the Server Address
select	@Direction=Direction
from	mapJobs
where	mapJobsID=@mapJobsID

if @Direction='IN'
	Begin
		update	mj
		set	DestServerAddressID=mjrp.ServerAddress
		from	mapJobs mj inner join mapJobsRunPrefs mjrp on mj.mapJobsID = mjrp.mapJobsID
		where	mj.mapJobsID=@mapJobsID
		and	mjrp.mapJobsQueueID = @mapJobsQueueID
	End
else
	Begin
		update	mj
		set	SourceServerAddressID=mjrp.ServerAddress
		from	mapJobs mj inner join mapJobsRunPrefs mjrp on mj.mapJobsID = mjrp.mapJobsID
		where	mj.mapJobsID=@mapJobsID
		and	mjrp.mapJobsQueueID = @mapJobsQueueID
	End


-- Update the Ftp info (if an override exists).
update	ftp
set	ftp.Path = mjrp.FtpPath,
	ftp.GetFileName =mjrp.FtpFileName 
from	mapJobsFTP ftp 
join 	mapJobsRunPrefs mjrp 
	on 	ftp.mapJobsID = mjrp.mapJobsID
where	ftp.mapJobsID=@mapJobsID
and	mjrp.mapJobsQueueID = @mapJobsQueueID
and	ftp.GetFileName is not null
and 	mjrp.FtpFileName is not null


-- Add the Email Notification 
declare @varEmail varchar(255),
	@varAdditionalEmail varchar(255)

-- Set the EmailTypes to -1 or -2; we'll change these back when the job is done.
update 	mapJobsEmailTo
set 	eeEmailTypesID = eeEmailTypesID * -1
where 	mapJobsID = @mapJobsID

select 	@varEmail = EmailAddress, 
	@varAdditionalEmail = AdditionalEmailAddress
from 	mapJobsRunPrefs
where	mapJobsID = @mapJobsID
and	mapJobsQueueID = @mapJobsQueueID

if IsNull(@varEmail, '') != ''
begin
	insert into mapJobsEmailTo select @mapJobsID, 1, @varEmail, 1
	insert into mapJobsEmailTo select @mapJobsID, 2, @varEmail, 1
	insert into mapJobsEmailTo select @mapJobsID, 5, @varEmail, 1
end

if IsNull(@varAdditionalEmail, '') != ''
begin
	insert into mapJobsEmailTo select @mapJobsID, 1, @varAdditionalEmail, 1
	insert into mapJobsEmailTo select @mapJobsID, 2, @varAdditionalEmail, 1
	insert into mapJobsEmailTo select @mapJobsID, 5, @varAdditionalEmail, 1
end



-- Set up the "AllowTermsToBeLoaded" registry Key.
if @Direction='IN'
begin
	-- delete the key if it's there.
	delete from mapJobsRegistry
	where mapJobsID = @mapJobsID
	and KeyValue = 'AllowTermsToBeLoaded'

	-- get the EmployersID and "LoadTerms" value from the prefs table.
	declare @intEmployersID int,
		@LoadTerms int

	select 	@intEmployersID = mapEmployersID
	from 	mapJobs
	where 	mapJobsID = @mapJobsID
	
	select 	@LoadTerms = IsNull(LoadTerms, 0)
	from 	mapJobsRunPrefs
	where	mapJobsID = @mapJobsID
	and	mapJobsQueueID = @mapJobsQueueID
	
	-- Put the key there if the prefs say so.
	if @LoadTerms = 1
		insert into mapJobsRegistry
			select @intEmployersID, @mapJobsID, 'AllowTermsToBeLoaded', 1
end

 
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO



