   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_CurrentJob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_CurrentJob]
GO



CREATE PROCEDURE [dbo].[sp_mcc_CurrentJob]
	(
			@intJobsID as int,
			@varEmployer as varchar(255) OUTPUT,
			@varJob as varchar(255) OUTPUT

     )  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will return the Employer & Job Name for the specified job
		(used to select a value from MCC combo box)
	
  
  
Inputs  :   mapJobsID
    
Returns :   Employer
			Job
 
  
Authors :  Richard W Collins	1/14/2008
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @varEmployer as varchar(255)
DECLARE @varJob as varchar(255)
DECLARE @intJobsID as int
  
SET @intJobsID = 402

EXEC sp_mcc_CurrentJob @intJobsID, @varEmployer OUTPUT, @varJob OUTPUT

PRINT @varEmployer
PRINT @varJob

*******************************************************************/  
  
    
/*  

DECLARE @varEmployer as varchar(255)
DECLARE @varJob as varchar(255)
DECLARE @intJobsID as int
  
SET @intJobsID = 402

EXEC sp_mcc_CurrentJob @intJobsID, @varEmployer OUTPUT, @varJob OUTPUT

PRINT @varEmployer
PRINT @varJob

*/  
  
SET NOCOUNT ON

SELECT 	@varEmployer = CAST(e.EmployerName as char(45)) + ' - [' + CAST(e.mapEmployersID as varchar) + ']',
		@varJob = CAST(mj.JobName as char(60)) + ' - [' + ISNULL(mj.Direction,'') + '] - [' + CAST(mj.mapJobsID as varchar) + ']'
FROM	mapJobs mj
		INNER JOIN mapEmployers e
			ON e.[mapEmployersID] = mj.[mapEmployersID]
WHERE	mj.[mapJobsID] = @intJobsID


		

SET NOCOUNT OFF





GO

