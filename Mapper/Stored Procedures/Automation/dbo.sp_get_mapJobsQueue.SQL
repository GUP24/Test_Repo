SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON
GO

CREATE procedure [stage].[sp_get_mapJobsQueue]		@mapJobsID	int	= 0

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			03/13/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				Get top 100 records from mapJobsQueue table.
**
** MODIFICATION HISTORY:	Hung Bui				04/21/2002	Only retrieve active job
							Christopher Richards	5/29/2003	Added Cast to Order 
							Steven Cudd				3/12/2004	Added @mapJobsID parameter
							Thuy Bui				11/12/2004	Per Al,
																I've asked Thuy to change the scheduling process to 
																insure that we include the employer in the sequencing.
							Richard W Collins		10/11/2005	TD#284 - Modified to pull only the 1st job and not 10
							Jeremy Gannaway			01/12/2012	Modified to not return jobs where WaitingOnEvent is true.
							Jeremy Gannaway			07/20/2013	Modified to not return jobs where Hold is true
							
**
*/

If @mapJobsID = 0
	Begin
		SELECT		TOP 1 
					mjq.*, mj.jobname, mj.Direction
		FROM		mapJobsQueue AS mjq
					INNER JOIN mapJobs AS mj ON mj.mapJobsID = mjq.mapJobsID
		WHERE		mjq.[Status] 	= 1		
		AND			mj.[ActiveJob] 	= 1
		AND			ISNULL(mjq.[WaitingOnEvent], 0) = 0
		AND			mjq.[Hold] = 0		
		ORDER BY
					CAST(mjq.[ScheduledDate] AS datetime),
					CAST(mjq.[ScheduledTime] AS datetime),
					-- TNB 20041112 CODECHANGE
					mjq.[mapEmployersID]
					
	End
Else
	Begin
		SELECT		CAST(mjq.[ScheduledDate] + ' ' + mjq.[ScheduledTime] as DateTime) as [Scheduled Date], 
					mjq.[Status]
		FROM		mapJobsQueue AS mjq
					--INNER JOIN mapJobs AS mj ON mj.mapJobsID = mjq.mapJobsID
		WHERE		mjq.[mapJobsID] = @mapJobsID
		AND			CAST([ScheduledDate] AS datetime) >= DATEADD(day, -60, GetDate())
		ORDER BY	
					CAST([ScheduledDate] AS datetime),
					CAST([ScheduledTime] AS datetime)
	End

END

GO

SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

Exec DBA.StageToDBO

GO