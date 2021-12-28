   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_SetJobRunMode]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_SetJobRunMode]
GO

CREATE procedure [dbo].sp_SetJobRunMode	@mapJobsID int,
						@mapJobsQueueID int,
						@DisableFTPStep Bit,
						@EditChecksOnly Bit

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/1/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get set the Process order for edit checks only and store the original state.
**
** MODIFICATION HISTORY:	

		Nathan Johsnon		11/08/2004	Modified
		Removed 'else' block from 'if @EditChecksOnly=1'.  Also
		changed so that outbound FTP steps are ALWAYS disabled 
		when running job from the web.
*/

Declare @ProcessStep int


-- Put Current ProcessOrder steps in the "hold" table.
insert	into	mapProcessOrderHold
select	mapProcessOrderID, @mapJobsQueueID, ActiveProcess
from	mapProcessOrder
where	mapJobsID=@mapJobsID

-- Disable outgoing FTP (and Delete-from-FTP) steps.
-- We don't want these run from the web.
update	mapProcessOrder
set	ActiveProcess=0
where	mapJobsID=@mapJobsID
and	mapFunctionsID In (17, 24, 25, 29)


-- disable all steps past the "Edit Checks" step that is not an Error Report.
if @EditChecksOnly=1
	Begin
		select	@ProcessStep=ProcessOrder
		from	mapProcessOrder
		where	mapJobsID=@mapJobsID
		and	mapFunctionsID = 2
		and	ProcessDescription LIKE '%edit checks%'

		update	mapProcessOrder
		set	ActiveProcess=0
		where	ProcessOrder>@ProcessStep
		and	mapJobsID=@mapJobsID
		and	mapFunctionsID Not In (5, 6)
	End

-- Disable the "download" FTP step if the user uploaded the file from the web.
if @DisableFTPStep=1
	Begin
		update	mapProcessOrder
		set	ActiveProcess=0
		where	mapJobsID=@mapJobsID
		and	mapFunctionsID = 19
	End
END

GO