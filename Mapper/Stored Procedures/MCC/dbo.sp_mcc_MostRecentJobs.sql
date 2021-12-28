   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_MostRecentJobs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_MostRecentJobs]
GO



CREATE PROCEDURE [dbo].[sp_mcc_MostRecentJobs]
	(
			@intmccLoginID as int

     )  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will return the JobID & Job Name for the most recent jobs
			from mcc
	
  
  
Inputs  :   mccLoginID
    
Returns :   (none)
 
  
Authors :  Richard W Collins	12/10/2007
  
History:   
  
Notes:    
  
Sample:  
  
exec  sp_mcc_MostRecentJobs 40
*******************************************************************/  
  
    
/*  

DECLARE @intmccLoginID as int
  
SET @intmccLoginID = 40

*/  
  
SET NOCOUNT ON

SELECT 	mjr.mapJobsID,
		mj.JobName,
		CAST(e.EmployerName as char(45)) + ' - [' + CAST(e.mapEmployersID as varchar) + ']' as EmpDisplay,
		CAST(mj.JobName as char(60)) + ' - [' + ISNULL(mj.Direction,'') + '] - [' + CAST(mj.mapJobsID as varchar) + ']' as JobDisplay
FROM	mapJobs mj
		INNER JOIN mapJobsRecent mjr
			ON mjr.[mapJobsID] = mj.[mapJobsID]
		INNER JOIN mapEmployers e
			ON e.[mapEmployersID] = mj.[mapEmployersID]
WHERE	mjr.[mccLoginID] = @intmccLoginID
ORDER by
		mjr.[JobOrder]

		

SET NOCOUNT OFF





GO

