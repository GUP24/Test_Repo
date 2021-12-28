   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CurrentJobCampusEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CurrentJobCampusEmployer]
GO



CREATE PROCEDURE [dbo].[sp_get_CurrentJobCampusEmployer]
								(
								@intCampusEmployersID 					as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return the Campus EmployerID for the currently executing job in Mapper

Inputs  :   None
		
Returns :   Campus EmployersID

Authors	:	Richard W Collins		Created		06/10/2008

History:	

Notes:		

Sample:

DECLARE		@intCampusEmployersID				int


EXEC 		sp_get_CurrentJobCampusEmployer 	@intCampusEmployersID OUTPUT


PRINT	(@intCampusEmployersID)


*******************************************************************/

IF(EXISTS(SELECT * FROM mapJobsQueue WHERE Status = 5))
BEGIN
	SELECT 	@intCampusEmployersID = E.EmployersID
	FROM	camEmployers E
			INNER JOIN [mapJobs] mj  
				ON 	Cast(mj.[mapEmployersID] as varchar) = E.[EmployerKey]  
				AND  mj.[Direction]   = 'IN'
			INNER JOIN mapJobsQueue mjq  
				ON mjq.[mapJobsID] = mj.[mapJobsID]  
				AND mjq.[Status] = 5  
END
ELSE
BEGIN
	SET @intCampusEmployersID = -1
END

RETURN