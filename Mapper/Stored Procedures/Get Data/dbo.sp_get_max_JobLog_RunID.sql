   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_max_JobLog_RunID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_max_JobLog_RunID]
GO



CREATE PROCEDURE dbo.sp_get_max_JobLog_RunID	(@intRunID as int OUTPUT)

AS


/******************************************************************
Purpose :   	This Proc will return the Max RunID from the mapJobsLog table

Inputs  :   	None

Output:			@intRunID
		
Returns :   	None

Authors	:	Christopher Richards		4/21/2002

History:	

Notes:		
				
*******************************************************************/

SELECT 	@intRunID = ISNULL((MAX(RunID) + 1),0)
FROM	mapJobsLog


GO

