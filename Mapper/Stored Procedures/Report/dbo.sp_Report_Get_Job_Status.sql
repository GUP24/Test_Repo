   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Report_Get_Job_Status]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Report_Get_Job_Status]
GO



CREATE PROCEDURE dbo.sp_Report_Get_Job_Status

WITH ENCRYPTION

AS


/******************************************************************
Purpose :   	This Proc will return the results of the Job Status

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		$Date

History:	

Notes:		
				
*******************************************************************/
SET NOCOUNT ON 

exec sp_Report_Get_Failed_Jobs
exec sp_Report_Get_OverDue_Jobs
exec sp_Report_Get_Jobs_Due_Today
exec sp_Report_Get_Completed_Jobs_Today



GO

